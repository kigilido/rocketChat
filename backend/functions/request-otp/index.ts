import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import {
  corsHeaders,
  generateCode,
  hashCode,
  json,
  maskPhone,
  normalizePhone,
  sendSms,
  twilioConfig,
} from "../_shared/otp.ts";

const CODE_TTL_SECONDS = 600;
const RESEND_COOLDOWN_SECONDS = 30;

/**
 * Escape hatch for local testing only. When OTP_DEV_MODE is "true" and Twilio is
 * not configured, the code is returned in the response instead of being texted.
 * It is deliberately opt-in so a misconfigured production deploy fails loudly
 * rather than handing out passcodes over the API.
 */
function devModeEnabled(): boolean {
  return (Deno.env.get("OTP_DEV_MODE") ?? "").toLowerCase() === "true";
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const payload = await req.json().catch(() => ({}));
    const phone = normalizePhone((payload as { phone?: unknown }).phone);
    if (!phone) {
      return json({ error: "Enter a valid phone number, including country code." }, 400);
    }

    const hasTwilio = twilioConfig() !== null;
    const devMode = devModeEnabled();

    if (!hasTwilio && !devMode) {
      console.error("request-otp: Twilio is not configured and OTP_DEV_MODE is off");
      return json({ error: "Verification is temporarily unavailable. Please try again later." }, 503);
    }

    const admin = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    );

    const { data: existing } = await admin
      .from("otp_codes")
      .select("created_at")
      .eq("phone", phone)
      .maybeSingle();

    if (existing?.created_at) {
      const elapsed = (Date.now() - new Date(existing.created_at).getTime()) / 1000;
      if (elapsed < RESEND_COOLDOWN_SECONDS) {
        const retryAfter = Math.ceil(RESEND_COOLDOWN_SECONDS - elapsed);
        return json(
          { error: `Hold on — you can request another code in ${retryAfter}s.`, retryAfter },
          429,
        );
      }
    }

    const code = generateCode();
    const codeHash = await hashCode(phone, code);
    const expiresAt = new Date(Date.now() + CODE_TTL_SECONDS * 1000).toISOString();

    const { error: upsertError } = await admin.from("otp_codes").upsert({
      phone,
      code_hash: codeHash,
      attempts: 0,
      expires_at: expiresAt,
      created_at: new Date().toISOString(),
    });

    if (upsertError) {
      console.error("Failed to store OTP", upsertError);
      return json({ error: "Could not start verification. Try again." }, 500);
    }

    if (!hasTwilio) {
      // Dev mode only — Twilio absent and explicitly allowed above.
      return json({ sent: true, delivered: false, maskedPhone: maskPhone(phone), devCode: code });
    }

    const result = await sendSms(
      phone,
      `${code} is your Rocket Chat verification code. It expires in 10 minutes.`,
    );

    if (!result.ok) {
      // The code was never delivered, so drop it — otherwise the 30s cooldown
      // would lock the user out of retrying with a corrected number.
      await admin.from("otp_codes").delete().eq("phone", phone);
      return json({ error: result.userMessage }, result.retryable ? 502 : 400);
    }

    return json({ sent: true, delivered: true, maskedPhone: maskPhone(phone) });
  } catch (err) {
    console.error("request-otp failed", err);
    return json({ error: "Could not start verification. Try again." }, 500);
  }
});
