/**
 * Brand asset + colour registry for the Rocket Chat branding package.
 *
 * The colour values mirror `ios-tagchat/RocketChat/Utilities/Theme.swift`
 * exactly — that file is the source of truth for the iOS app, and this list
 * must be kept in step with it so the site and the app never drift apart.
 */

export interface BrandColor {
  name: string;
  hex: string;
  rgb: string;
  usage: string;
  /** Token name as written in the iOS Theme enum. */
  swiftToken: string;
}

export interface BrandColorGroup {
  title: string;
  description: string;
  colors: BrandColor[];
}

export interface BrandMark {
  id: string;
  name: string;
  status: "retired" | "current" | "web";
  era: string;
  src: string;
  description: string;
  rationale: string;
  /** Downloadable renditions, largest first. */
  sizes: { label: string; href: string }[];
  /** Rendered on a light chequer instead of the dark canvas when true. */
  invertPreview?: boolean;
}

export const BRAND_KIT_HREF = "/rocket-chat-brand-kit.zip" as const;

/**
 * Printable brand guide, generated from this very module by
 * `web/scripts/build-brand-pdf.ts`. Re-run that script after changing anything
 * below so the document and the site stay in step.
 */
export const BRAND_PDF_HREF = "/rocket-chat-brand-guide.pdf" as const;

export const BRAND_MARKS: BrandMark[] = [
  {
    id: "v1",
    name: "Scanner Frame",
    status: "retired",
    era: "Original app icon",
    src: "/brand/app-icon-v1.png",
    description:
      "Four thick neon scanner brackets enclosing a solid speech bubble. The brackets run lime on the left edge and cyan on the right, with a heavy outer glow on every stroke.",
    rationale:
      "The first mark stated the concept literally — scan a thing, start a conversation. It reads well at large sizes but the heavy glow and thick strokes fill in and turn muddy once the icon is scaled down to a home screen.",
    sizes: [
      { label: "1024", href: "/brand/app-icon-v1-1024.png" },
      { label: "512", href: "/brand/app-icon-v1-512.png" },
      { label: "256", href: "/brand/app-icon-v1-256.png" },
      { label: "128", href: "/brand/app-icon-v1-128.png" },
      { label: "64", href: "/brand/app-icon-v1-64.png" },
    ],
  },
  {
    id: "v2",
    name: "Scanner Frame, refined",
    status: "current",
    era: "Current app icon — shipping on TestFlight",
    src: "/brand/app-icon-v2.png",
    description:
      "The same idea, restrained. The brackets thin to hairlines and retreat to the corners, the speech bubble becomes an outline, and the lime-to-cyan gradient sweeps across the bubble itself rather than the frame.",
    rationale:
      "Pulling weight out of the frame lets the bubble carry the mark. The negative space in the middle survives scaling, so the icon stays legible at 64px where the original filled in — and the restraint reads as more premium next to other apps.",
    sizes: [
      { label: "1024", href: "/brand/app-icon-v2-1024.png" },
      { label: "512", href: "/brand/app-icon-v2-512.png" },
      { label: "256", href: "/brand/app-icon-v2-256.png" },
      { label: "180", href: "/brand/app-icon-v2-180.png" },
      { label: "128", href: "/brand/app-icon-v2-128.png" },
      { label: "64", href: "/brand/app-icon-v2-64.png" },
    ],
  },
  {
    id: "web",
    name: "Rocket",
    status: "web",
    era: "Website favicon and touch icon",
    src: "/brand/web-rocket.png",
    description:
      "A head-on geometric rocket filled with the lime-to-cyan gradient, sitting inside faint concentric scanner rings that echo the app's radar language.",
    rationale:
      "The website needed a mark that survives a 16px browser tab, where the speech bubble outline disappears entirely. A solid silhouette holds its shape at any size, and the rocket ties the favicon to the Rocket Chat name.",
    sizes: [
      { label: "1024", href: "/brand/web-rocket-1024.png" },
      { label: "512", href: "/brand/web-rocket-512.png" },
      { label: "256", href: "/brand/web-rocket-256.png" },
      { label: "128", href: "/brand/web-rocket-128.png" },
      { label: "64", href: "/brand/web-rocket-64.png" },
      { label: "32", href: "/brand/web-rocket-32.png" },
      { label: "16", href: "/brand/web-rocket-16.png" },
    ],
  },
];

export const BRAND_COLORS: BrandColorGroup[] = [
  {
    title: "Accents",
    description: "The signature pair. Lime leads, cyan resolves — always in that order, always top-left to bottom-right.",
    colors: [
      {
        name: "Electric Lime",
        hex: "#C6FF4D",
        rgb: "198, 255, 77",
        usage: "Primary accent, active states, focus rings, key actions",
        swiftToken: "Theme.accent",
      },
      {
        name: "Signal Cyan",
        hex: "#4DE1FF",
        rgb: "77, 225, 255",
        usage: "Secondary accent, gradient terminus, depth",
        swiftToken: "Theme.cyan",
      },
    ],
  },
  {
    title: "Surfaces",
    description: "Three near-black steps. Depth comes from stacking these, never from drop shadows.",
    colors: [
      {
        name: "Canvas",
        hex: "#0A0B10",
        rgb: "10, 11, 16",
        usage: "App and page background",
        swiftToken: "Theme.background",
      },
      {
        name: "Surface",
        hex: "#14161F",
        rgb: "20, 22, 31",
        usage: "Cards, sheets, grouped rows",
        swiftToken: "Theme.surface",
      },
      {
        name: "Surface Elevated",
        hex: "#1C1F2B",
        rgb: "28, 31, 43",
        usage: "Raised panels, menus, the layer above a card",
        swiftToken: "Theme.surfaceElevated",
      },
    ],
  },
  {
    title: "Text",
    description: "A three-step hierarchy. Never introduce a fourth — reach for spacing or weight instead.",
    colors: [
      {
        name: "Text Primary",
        hex: "#F4F6FB",
        rgb: "244, 246, 251",
        usage: "Headings and body copy",
        swiftToken: "Theme.textPrimary",
      },
      {
        name: "Text Secondary",
        hex: "#9AA0B2",
        rgb: "154, 160, 178",
        usage: "Supporting copy, captions, inactive tabs",
        swiftToken: "Theme.textSecondary",
      },
      {
        name: "Text Tertiary",
        hex: "#5C6072",
        rgb: "92, 96, 114",
        usage: "Timestamps, metadata, legal footnotes",
        swiftToken: "Theme.textTertiary",
      },
    ],
  },
  {
    title: "Status",
    description: "Reserved meanings. These three never appear as decoration.",
    colors: [
      {
        name: "Danger",
        hex: "#FF5C72",
        rgb: "255, 92, 114",
        usage: "Destructive actions, blocking, errors",
        swiftToken: "Theme.danger",
      },
      {
        name: "Lost Amber",
        hex: "#FFAE2B",
        rgb: "255, 174, 43",
        usage: "Lost & Found — lost items",
        swiftToken: "LostFound lost tint",
      },
      {
        name: "Found Mint",
        hex: "#35F0B0",
        rgb: "53, 240, 176",
        usage: "Lost & Found — found items",
        swiftToken: "LostFound found tint",
      },
    ],
  },
];

export const BRAND_GRADIENT = {
  name: "Accent Gradient",
  css: "linear-gradient(135deg, #C6FF4D 0%, #4DE1FF 100%)",
  swift: "LinearGradient(colors: [accent, cyan], startPoint: .topLeading, endPoint: .bottomTrailing)",
} as const;

export const BRAND_RULES = {
  dos: [
    "Place the mark on the canvas black or on a photograph dark enough to hold it.",
    "Keep clear space of at least 25% of the mark's width on every side.",
    "Run the gradient top-left to bottom-right so lime always precedes cyan.",
    "Use the rocket below 64px, where the bubble outline stops resolving.",
  ],
  donts: [
    "Do not place the mark on white or any light background — the glow disappears.",
    "Do not recolour the gradient, reverse it, or substitute a single flat colour.",
    "Do not add an outer stroke, drop shadow, or rounded-corner mask; iOS applies its own.",
    "Do not stretch, rotate, or set the mark at an angle.",
    "Do not reintroduce the retired mark alongside the current one.",
  ],
} as const;

export const BRAND_TYPOGRAPHY = {
  primary: {
    name: "SF Pro",
    detail: "iOS system font via Dynamic Type",
    note: "The app uses the system face throughout, so text scales with the user's accessibility settings.",
  },
  web: {
    name: "System UI stack",
    detail: "-apple-system, Segoe UI, Roboto, sans-serif",
    note: "The site mirrors the app by resolving to SF Pro on Apple devices and the closest native face elsewhere.",
  },
  mono: {
    name: "Monospace",
    detail: "ui-monospace, SFMono-Regular, Menlo",
    note: "Reserved for plate readings, verification codes, and the eyebrow labels above section headings.",
  },
} as const;
