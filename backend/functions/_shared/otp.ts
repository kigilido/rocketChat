/**
 * Shared helpers for the phone one-time-passcode sign-in flow.
 */

export const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
};

export function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

/**
 * Normalise user input to a compact E.164 string (`+` followed by digits).
 *
 * A leading `+` is authoritative. Otherwise we apply the usual trunk-prefix
 * rules: `00` is the international prefix, and a bare national number is
 * qualified with TWILIO_DEFAULT_COUNTRY_CODE when one is configured.
 * Returns null when the result cannot plausibly be a phone number.
 */
export function normalizePhone(raw: unknown): string | null {
  if (typeof raw !== "string") return null;
  const trimmed = raw.trim();
  if (!trimmed) return null;

  const hadPlus = trimmed.startsWith("+");
  let digits = trimmed.replace(/[^\d]/g, "");
  if (!digits) return null;

  if (!hadPlus) {
    if (digits.startsWith("00")) {
      digits = digits.slice(2);
    } else {
      const cc = (Deno.env.get("TWILIO_DEFAULT_COUNTRY_CODE") ?? "").replace(/[^\d]/g, "");
      // Only prepend when the number really looks national (no country code).
      if (cc && !digits.startsWith(cc) && digits.length <= 10) {
        digits = `${cc}${digits.replace(/^0+/, "")}`;
      }
    }
  }

  if (digits.length < 8 || digits.length > 15) return null;
  return `+${digits}`;
}

/** `+15551234567` -> `+1 ••• 4567`, safe to echo back to the client. */
export function maskPhone(phone: string): string {
  const digits = phone.replace(/[^\d]/g, "");
  if (digits.length < 4) return "•••";
  return `+${digits.slice(0, digits.length - 7 > 0 ? digits.length - 10 : 1)} ••• ${digits.slice(-4)}`;
}

/** Deterministic login email derived from the phone number. */
export function emailForPhone(phone: string): string {
  return `${phone.replace(/[^\d]/g, "")}@phone.rocketchat.app`;
}

const encoder = new TextEncoder();

/** SHA-256 of the code, peppered with a server-only secret. */
export async function hashCode(phone: string, code: string): Promise<string> {
  const pepper = Deno.env.get("OTP_PEPPER") ?? Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  const digest = await crypto.subtle.digest("SHA-256", encoder.encode(`${phone}:${code}:${pepper}`));
  return Array.from(new Uint8Array(digest))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

/**
 * SHA-256 of the E.164 number, unpeppered on purpose.
 *
 * This is the contacts-directory key: the client hashes address-book numbers
 * locally with the exact same algorithm so it can ask "which of these are on the
 * app?" without ever uploading a phone number. A server-only pepper would make
 * that impossible, and the directory table it feeds is unreadable by clients
 * anyway — you can only resolve a hash you already knew the number for.
 */
export async function hashPhone(phone: string): Promise<string> {
  const digest = await crypto.subtle.digest("SHA-256", encoder.encode(phone));
  return Array.from(new Uint8Array(digest))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

/** Cryptographically random 6-digit code, rejection-sampled to stay uniform. */
export function generateCode(): string {
  const buf = new Uint32Array(1);
  const limit = Math.floor(0xffffffff / 1_000_000) * 1_000_000;
  let value = 0;
  do {
    crypto.getRandomValues(buf);
    value = buf[0];
  } while (value >= limit);
  return (value % 1_000_000).toString().padStart(6, "0");
}

/** Constant-time string comparison to avoid leaking the digest byte by byte. */
export function timingSafeEqual(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

// MARK: - Twilio

interface TwilioConfig {
  sid: string;
  token: string;
  /** Either a Messaging Service SID (preferred) or a plain From number. */
  messagingServiceSid?: string;
  from?: string;
}

/** Read Twilio credentials, or null when the account isn't configured yet. */
export function twilioConfig(): TwilioConfig | null {
  const sid = Deno.env.get("TWILIO_ACCOUNT_SID")?.trim();
  const token = Deno.env.get("TWILIO_AUTH_TOKEN")?.trim();
  const messagingServiceSid = Deno.env.get("TWILIO_MESSAGING_SERVICE_SID")?.trim();
  const from = Deno.env.get("TWILIO_FROM_NUMBER")?.trim();

  if (!sid || !token) return null;
  if (!messagingServiceSid && !from) return null;

  return { sid, token, messagingServiceSid, from };
}

export type SmsResult =
  | { ok: true; sid: string }
  | { ok: false; userMessage: string; retryable: boolean; code?: number };

/**
 * Twilio error codes worth translating for the person staring at the screen.
 * Everything else collapses into a generic retryable message.
 * https://www.twilio.com/docs/api/errors
 */
const TWILIO_USER_ERRORS: Record<number, { message: string; retryable: boolean }> = {
  21211: { message: "That phone number isn't valid. Check it and try again.", retryable: false },
  21214: { message: "That phone number isn't reachable by SMS.", retryable: false },
  21266: { message: "That number can't receive messages from us.", retryable: false },
  21408: { message: "We can't send SMS to that country yet.", retryable: false },
  21606: { message: "Verification is misconfigured. Please contact support.", retryable: false },
  21610: { message: "This number unsubscribed from our messages. Reply START to resume.", retryable: false },
  21612: { message: "We can't deliver SMS to that carrier.", retryable: false },
  21614: { message: "That number can't receive text messages.", retryable: false },
  30006: { message: "That number can't receive text messages.", retryable: false },
  // Trial accounts may only message numbers verified in the Twilio console.
  21608: {
    message: "This number isn't verified on our SMS trial account yet.",
    retryable: false,
  },
};

/**
 * Deliver the code over SMS via Twilio.
 *
 * The caller is expected to have checked `twilioConfig()` first — this returns a
 * non-retryable failure rather than silently succeeding when it's missing, so a
 * misconfigured deploy can never look like a delivered message.
 */
export async function sendSms(phone: string, body: string): Promise<SmsResult> {
  const config = twilioConfig();
  if (!config) {
    return {
      ok: false,
      userMessage: "Verification is temporarily unavailable. Please try again later.",
      retryable: false,
    };
  }

  const params = new URLSearchParams({ To: phone, Body: body });
  if (config.messagingServiceSid) {
    params.set("MessagingServiceSid", config.messagingServiceSid);
  } else if (config.from) {
    params.set("From", config.from);
  }

  let res: Response;
  try {
    res = await fetch(`https://api.twilio.com/2010-04-01/Accounts/${config.sid}/Messages.json`, {
      method: "POST",
      headers: {
        Authorization: `Basic ${btoa(`${config.sid}:${config.token}`)}`,
        "Content-Type": "application/x-www-form-urlencoded",
      },
      body: params.toString(),
      signal: AbortSignal.timeout(10_000),
    });
  } catch (err) {
    console.error("Twilio request failed", err);
    return {
      ok: false,
      userMessage: "Couldn't reach our SMS provider. Try again in a moment.",
      retryable: true,
    };
  }

  const payload = (await res.json().catch(() => ({}))) as {
    sid?: string;
    code?: number;
    message?: string;
    status?: string;
  };

  if (res.ok && payload.sid) {
    // `failed`/`undelivered` can come back synchronously for some carriers.
    if (payload.status === "failed" || payload.status === "undelivered") {
      console.error("Twilio reported immediate failure", payload);
      return {
        ok: false,
        userMessage: "That message couldn't be delivered. Check the number and try again.",
        retryable: false,
      };
    }
    return { ok: true, sid: payload.sid };
  }

  // Never log the auth token or full destination number.
  console.error("Twilio send failed", { status: res.status, code: payload.code, message: payload.message });

  const known = payload.code ? TWILIO_USER_ERRORS[payload.code] : undefined;
  if (known) {
    return { ok: false, userMessage: known.message, retryable: known.retryable, code: payload.code };
  }

  // 4xx from Twilio is our fault (bad config/params); 5xx is worth a retry.
  const retryable = res.status >= 500;
  return {
    ok: false,
    userMessage: retryable
      ? "Our SMS provider is having trouble. Try again in a moment."
      : "We couldn't send a code to that number.",
    retryable,
    code: payload.code,
  };
}
