/**
 * Single source of truth for the public Rocket Chat site.
 *
 * PLACEHOLDERS — replace these two values before production deployment.
 * They are intentionally left as bracketed placeholders so they are obvious
 * on every page. Changing them here updates all three pages at once.
 */
export const LEGAL_BUSINESS_NAME = "[LEGAL/BUSINESS NAME]" as const;
export const SUPPORT_EMAIL = "[SUPPORT EMAIL]" as const;

/** True while a placeholder is still unfilled, used to flag it visually. */
export const isPlaceholder = (value: string): boolean => value.startsWith("[") && value.endsWith("]");

export const SITE = {
  appName: "Rocket Chat",
  platform: "iOS",
  origin: "https://photobeam.app",
  effectiveDate: "August 16, 2026",
  copyrightYear: "2026",
  paths: {
    overview: "/rocket-chat",
    privacy: "/privacy",
    terms: "/terms",
  },
} as const;

export const CANONICAL = {
  overview: `${SITE.origin}${SITE.paths.overview}`,
  privacy: `${SITE.origin}${SITE.paths.privacy}`,
  terms: `${SITE.origin}${SITE.paths.terms}`,
} as const;

/**
 * The disclosure the iOS application shows next to the button that requests a
 * verification code. Quoted verbatim on the overview page so a compliance
 * reviewer can see the exact language.
 */
export const IN_APP_DISCLOSURE =
  "By requesting a verification code, you agree to receive an SMS from Rocket Chat for account verification and authentication. One message per request. Message and data rates may apply." as const;
