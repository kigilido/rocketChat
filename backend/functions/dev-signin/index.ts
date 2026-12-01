// DEV ONLY — passwordless bypass of the phone/OTP flow.
//
// This mints a real Supabase session for a throwaway demo account so the app can
// be used end to end (RLS, realtime, storage) while SMS sign-in is being fixed.
// It deliberately avoids the magiclink `/auth/v1/verify` exchange, which is the
// step currently failing with a 403.
//
// REMOVE THIS FUNCTION BEFORE SHIPPING: anyone with the anon key can call it and
// receive credentials for a demo account.

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { corsHeaders, json } from "../_shared/otp.ts";

/** Stable password per slot — derived from the service key so it isn't a literal. */
async function passwordForSlot(slot: string): Promise<string> {
  const secret = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  const bytes = new TextEncoder().encode(`rocketchat-demo:${slot}:${secret}`);
  const digest = await crypto.subtle.digest("SHA-256", bytes);
  return Array.from(new Uint8Array(digest))
    .slice(0, 24)
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (Deno.env.get("DEV_SIGNIN_DISABLED") === "true") {
    return json({ error: "Demo sign in is turned off." }, 403);
  }

  try {
    const payload = (await req.json().catch(() => ({}))) as { slot?: unknown };
    // Slots let you sign in as two different people to test both sides of a chat.
    const rawSlot = typeof payload.slot === "string" ? payload.slot : "1";
    const slot = rawSlot.replace(/[^a-z0-9]/gi, "").slice(0, 8) || "1";

    const email = `demo.${slot}@rocketchat.app`;
    const password = await passwordForSlot(slot);

    const admin = createClient(
      Deno.env.get("SUPABASE_URL")!,
      Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    );

    // Create on first use; otherwise reset the password so the slot always works
    // even if the row was touched by hand.
    const { error: createError } = await admin.auth.admin.createUser({
      email,
      password,
      email_confirm: true,
      user_metadata: { phone: `demo-${slot}`, is_demo: true },
    });

    if (createError) {
      const alreadyExists = `${createError.message}`.toLowerCase().includes("already");
      if (!alreadyExists) {
        console.error("dev-signin create failed", createError);
        return json({ error: "Could not start demo mode." }, 500);
      }

      const { data: list, error: listError } = await admin.auth.admin.listUsers();
      const existing = list?.users.find((u) => u.email === email);

      if (listError || !existing) {
        console.error("dev-signin lookup failed", listError);
        return json({ error: "Could not start demo mode." }, 500);
      }

      const { error: updateError } = await admin.auth.admin.updateUserById(existing.id, {
        password,
        email_confirm: true,
      });

      if (updateError) {
        console.error("dev-signin password reset failed", updateError);
        return json({ error: "Could not start demo mode." }, 500);
      }
    }

    return json({ email, password, slot });
  } catch (err) {
    console.error("dev-signin failed", err);
    return json({ error: "Could not start demo mode." }, 500);
  }
});
