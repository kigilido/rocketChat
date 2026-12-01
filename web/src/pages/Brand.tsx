import { ArrowRight, Check, Copy, Download, FileText } from "lucide-react";
import { useCallback, useState } from "react";

import Seo from "@/components/Seo";
import {
  BRAND_COLORS,
  BRAND_GRADIENT,
  BRAND_KIT_HREF,
  BRAND_MARKS,
  BRAND_PDF_HREF,
  BRAND_RULES,
  BRAND_TYPOGRAPHY,
  type BrandMark,
} from "@/config/brand";
import { SITE } from "@/config/site";
import { cn } from "@/lib/utils";

const STATUS_STYLES: Record<BrandMark["status"], { label: string; className: string }> = {
  retired: { label: "Retired", className: "border-white/15 bg-white/[0.06] text-[hsl(var(--text-secondary))]" },
  current: { label: "Current — in the app", className: "border-lime/40 bg-lime/[0.12] text-lime" },
  web: { label: "Website mark", className: "border-cyan/40 bg-cyan/[0.12] text-cyan" },
};

/** Eyebrow + heading pair used above each major section. */
const SectionHeading = ({ eyebrow, title, blurb }: { eyebrow: string; title: string; blurb?: string }) => (
  <div className="mb-8 max-w-2xl">
    <p className="font-mono-ui text-[0.7rem] font-medium uppercase tracking-[0.22em] text-lime">{eyebrow}</p>
    <h2 className="mt-3 text-[1.7rem] font-bold tracking-[-0.025em] text-foreground sm:text-[2rem]">{title}</h2>
    {blurb ? <p className="mt-3 text-[0.98rem] leading-relaxed text-muted-foreground">{blurb}</p> : null}
  </div>
);

/** A colour chip that copies its hex value to the clipboard when clicked. */
const Swatch = ({
  hex,
  name,
  rgb,
  usage,
  swiftToken,
  copied,
  onCopy,
}: {
  hex: string;
  name: string;
  rgb: string;
  usage: string;
  swiftToken: string;
  copied: boolean;
  onCopy: (hex: string) => void;
}) => (
  <button
    type="button"
    onClick={() => onCopy(hex)}
    className="group flex w-full flex-col overflow-hidden rounded-2xl border border-white/[0.08] bg-surface text-left transition-colors hover:border-lime/40"
    aria-label={`Copy ${name} hex value ${hex}`}
  >
    <span className="relative block h-24 w-full" style={{ backgroundColor: hex }}>
      <span
        className={cn(
          "absolute right-3 top-3 grid h-7 w-7 place-items-center rounded-full bg-black/35 backdrop-blur-sm transition-opacity",
          copied ? "opacity-100" : "opacity-0 group-hover:opacity-100",
        )}
      >
        {copied ? (
          <Check className="h-3.5 w-3.5 text-white" strokeWidth={2.6} />
        ) : (
          <Copy className="h-3.5 w-3.5 text-white" strokeWidth={2.2} />
        )}
      </span>
    </span>

    <span className="flex flex-1 flex-col gap-1 p-4">
      <span className="text-[0.95rem] font-semibold text-foreground">{name}</span>
      <span className="font-mono-ui text-[0.8rem] text-lime">{copied ? "Copied" : hex}</span>
      <span className="font-mono-ui text-[0.72rem] text-[hsl(var(--text-tertiary))]">rgb({rgb})</span>
      <span className="mt-2 text-[0.8rem] leading-relaxed text-muted-foreground">{usage}</span>
      <span className="mt-1.5 font-mono-ui text-[0.7rem] text-[hsl(var(--text-tertiary))]">{swiftToken}</span>
    </span>
  </button>
);

const MarkCard = ({ mark }: { mark: BrandMark }) => {
  const status = STATUS_STYLES[mark.status];

  return (
    <article className="overflow-hidden rounded-[1.125rem] border border-white/[0.08] bg-surface">
      <div className="grid gap-0 md:grid-cols-[minmax(0,17rem)_minmax(0,1fr)]">
        <div className="relative grid place-items-center border-b border-white/[0.07] bg-[#0A0B10] p-8 md:border-b-0 md:border-r">
          <img
            src={mark.src}
            alt={`${mark.name} — ${status.label}`}
            width={240}
            height={240}
            loading="lazy"
            className="h-40 w-40 rounded-[1.6rem] sm:h-48 sm:w-48"
          />
        </div>

        <div className="p-6 sm:p-7">
          <div className="flex flex-wrap items-center gap-2.5">
            <span
              className={cn(
                "inline-flex items-center rounded-full border px-2.5 py-1 font-mono-ui text-[0.68rem] font-medium uppercase tracking-[0.12em]",
                status.className,
              )}
            >
              {status.label}
            </span>
            <span className="text-[0.78rem] text-[hsl(var(--text-tertiary))]">{mark.era}</span>
          </div>

          <h3 className="mt-3.5 text-[1.3rem] font-bold tracking-[-0.02em] text-foreground">{mark.name}</h3>
          <p className="mt-2.5 text-[0.93rem] leading-relaxed text-muted-foreground">{mark.description}</p>

          <p className="mt-4 rounded-xl border border-white/[0.07] bg-background/60 p-3.5 text-[0.87rem] leading-relaxed text-[hsl(var(--text-secondary))]">
            <span className="font-semibold text-foreground">Why it looks this way. </span>
            {mark.rationale}
          </p>

          <div className="mt-5">
            <p className="font-mono-ui text-[0.68rem] font-medium uppercase tracking-[0.18em] text-[hsl(var(--text-tertiary))]">
              Download PNG
            </p>
            <div className="mt-2.5 flex flex-wrap gap-2">
              {mark.sizes.map((size) => (
                <a
                  key={size.href}
                  href={size.href}
                  download
                  className="rounded-lg border border-white/[0.1] bg-surface-elevated px-3 py-1.5 font-mono-ui text-[0.78rem] text-foreground transition-colors hover:border-lime/50 hover:text-lime"
                >
                  {size.label}px
                </a>
              ))}
            </div>
          </div>
        </div>
      </div>
    </article>
  );
};

const Brand = () => {
  const [copiedHex, setCopiedHex] = useState<string | null>(null);

  const handleCopy = useCallback((hex: string): void => {
    navigator.clipboard
      .writeText(hex)
      .then(() => {
        setCopiedHex(hex);
        window.setTimeout(() => setCopiedHex(null), 1600);
      })
      .catch(() => {
        console.error("Clipboard write was blocked by the browser");
      });
  }, []);

  return (
    <>
      <Seo
        title="Brand kit — Rocket Chat"
        description="Logos, colour palette, typography and usage rules for Rocket Chat."
        canonical={`${SITE.origin}/brand`}
        noindex
      />

      {/* Hero */}
      <section className="relative overflow-hidden border-b border-white/[0.07]">
        <div className="pointer-events-none absolute inset-0 bg-scanner-grid opacity-[0.55]" aria-hidden="true" />
        <div className="container relative max-w-5xl py-16 sm:py-20">
          <p className="font-mono-ui text-[0.7rem] font-medium uppercase tracking-[0.22em] text-lime">
            {SITE.appName} — Brand kit
          </p>
          <h1 className="mt-4 max-w-2xl text-[2.3rem] font-bold leading-[1.08] tracking-[-0.035em] text-foreground sm:text-[3rem]">
            Every mark, colour and rule <span className="text-gradient-accent">in one place</span>.
          </h1>
          <p className="mt-5 max-w-xl text-[1.02rem] leading-relaxed text-muted-foreground">
            Three marks tell the story so far: the original app icon, the refined icon shipping today, and the rocket
            built for the browser tab. Everything below is the real file from the project, not a recreation.
          </p>

          <div className="mt-8 flex flex-wrap items-center gap-3">
            <a
              href={BRAND_PDF_HREF}
              download
              className="inline-flex items-center gap-2 rounded-full bg-gradient-accent px-5 py-3 text-[0.92rem] font-semibold text-background transition-transform hover:scale-[1.02]"
            >
              <FileText className="h-4 w-4" strokeWidth={2.5} />
              Download the PDF guide
            </a>
            <a
              href={BRAND_KIT_HREF}
              download
              className="inline-flex items-center gap-2 rounded-full border border-white/[0.14] bg-surface px-5 py-3 text-[0.92rem] font-semibold text-foreground transition-colors hover:border-lime/50 hover:text-lime"
            >
              <Download className="h-4 w-4" strokeWidth={2.5} />
              Download the full kit
            </a>
          </div>

          <p className="mt-4 font-mono-ui text-[0.76rem] leading-relaxed text-[hsl(var(--text-tertiary))]">
            PDF · 10 pages · US Letter&nbsp;&nbsp;/&nbsp;&nbsp;ZIP · 22 PNGs up to 1024px, guide included
          </p>
        </div>
      </section>

      {/* Marks */}
      <section className="container max-w-5xl py-16 sm:py-20">
        <SectionHeading
          eyebrow="01 — Logos"
          title="The marks"
          blurb="The app icon was redrawn once. Both versions are included so you keep the history, but only the current one should appear anywhere public."
        />
        <div className="flex flex-col gap-5">
          {BRAND_MARKS.map((mark) => (
            <MarkCard key={mark.id} mark={mark} />
          ))}
        </div>
      </section>

      {/* Evolution */}
      <section className="border-y border-white/[0.07] bg-surface/40">
        <div className="container max-w-5xl py-16 sm:py-20">
          <SectionHeading
            eyebrow="02 — Evolution"
            title="What changed, and why"
            blurb="The concept never moved. Only the weight did."
          />

          <div className="flex flex-col items-center gap-5 rounded-[1.125rem] border border-white/[0.08] bg-surface p-6 sm:flex-row sm:p-8">
            <div className="flex flex-1 flex-col items-center gap-3 text-center">
              <img
                src="/brand/app-icon-v1-256.png"
                alt="Original app icon"
                width={112}
                height={112}
                loading="lazy"
                className="h-28 w-28 rounded-[1.3rem]"
              />
              <p className="text-[0.9rem] font-semibold text-foreground">Solid bubble, heavy frame</p>
              <p className="text-[0.82rem] leading-relaxed text-muted-foreground">Fills in below 128px</p>
            </div>

            <ArrowRight
              className="h-6 w-6 shrink-0 rotate-90 text-lime sm:rotate-0"
              strokeWidth={2.2}
              aria-hidden="true"
            />

            <div className="flex flex-1 flex-col items-center gap-3 text-center">
              <img
                src="/brand/app-icon-v2-256.png"
                alt="Current app icon"
                width={112}
                height={112}
                loading="lazy"
                className="h-28 w-28 rounded-[1.3rem]"
              />
              <p className="text-[0.9rem] font-semibold text-foreground">Outlined bubble, corner ticks</p>
              <p className="text-[0.82rem] leading-relaxed text-muted-foreground">Holds its shape at 64px</p>
            </div>
          </div>
        </div>
      </section>

      {/* Colour */}
      <section className="container max-w-5xl py-16 sm:py-20">
        <SectionHeading
          eyebrow="03 — Colour"
          title="The palette"
          blurb="Eleven colours, no more. These values are lifted straight from the app's theme file, so the site and the app can never drift apart. Click any swatch to copy its hex."
        />

        <div className="mb-10 overflow-hidden rounded-[1.125rem] border border-white/[0.08]">
          <div className="h-28 w-full" style={{ backgroundImage: BRAND_GRADIENT.css }} />
          <div className="bg-surface p-5">
            <p className="text-[0.95rem] font-semibold text-foreground">{BRAND_GRADIENT.name}</p>
            <p className="mt-1.5 font-mono-ui text-[0.78rem] leading-relaxed text-[hsl(var(--text-secondary))]">
              {BRAND_GRADIENT.css}
            </p>
            <p className="mt-2 text-[0.85rem] leading-relaxed text-muted-foreground">
              The signature. Used on primary actions and highlights — never as a page background.
            </p>
          </div>
        </div>

        <div className="flex flex-col gap-10">
          {BRAND_COLORS.map((group) => (
            <div key={group.title}>
              <h3 className="text-[1.1rem] font-bold tracking-[-0.015em] text-foreground">{group.title}</h3>
              <p className="mt-1.5 max-w-2xl text-[0.9rem] leading-relaxed text-muted-foreground">
                {group.description}
              </p>
              <div className="mt-4 grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
                {group.colors.map((color) => (
                  <Swatch
                    key={color.hex}
                    hex={color.hex}
                    name={color.name}
                    rgb={color.rgb}
                    usage={color.usage}
                    swiftToken={color.swiftToken}
                    copied={copiedHex === color.hex}
                    onCopy={handleCopy}
                  />
                ))}
              </div>
            </div>
          ))}
        </div>
      </section>

      {/* Typography */}
      <section className="border-y border-white/[0.07] bg-surface/40">
        <div className="container max-w-5xl py-16 sm:py-20">
          <SectionHeading
            eyebrow="04 — Typography"
            title="Type"
            blurb="No licensed typeface to buy or embed. The brand uses the system face on every platform, which keeps it fast and accessible by default."
          />
          <div className="grid gap-4 sm:grid-cols-3">
            {[BRAND_TYPOGRAPHY.primary, BRAND_TYPOGRAPHY.web, BRAND_TYPOGRAPHY.mono].map((face, index) => (
              <div key={face.name} className="rounded-2xl border border-white/[0.08] bg-surface p-5">
                <p
                  className={cn(
                    "text-[2rem] font-bold tracking-[-0.03em] text-foreground",
                    index === 2 && "font-mono-ui text-[1.75rem] font-medium",
                  )}
                >
                  Aa
                </p>
                <p className="mt-3 text-[0.95rem] font-semibold text-foreground">{face.name}</p>
                <p className="mt-1 font-mono-ui text-[0.75rem] leading-relaxed text-lime">{face.detail}</p>
                <p className="mt-2.5 text-[0.85rem] leading-relaxed text-muted-foreground">{face.note}</p>
              </div>
            ))}
          </div>
        </div>
      </section>

      {/* Usage */}
      <section className="container max-w-5xl py-16 sm:py-20">
        <SectionHeading eyebrow="05 — Usage" title="Rules" blurb="Short enough that anyone can follow them." />
        <div className="grid gap-4 sm:grid-cols-2">
          <div className="rounded-[1.125rem] border border-lime/25 bg-lime/[0.05] p-6">
            <p className="font-mono-ui text-[0.72rem] font-medium uppercase tracking-[0.18em] text-lime">Do</p>
            <ul className="mt-4 flex flex-col gap-3">
              {BRAND_RULES.dos.map((rule) => (
                <li key={rule} className="flex gap-2.5 text-[0.9rem] leading-relaxed text-[hsl(var(--text-secondary))]">
                  <Check className="mt-0.5 h-4 w-4 shrink-0 text-lime" strokeWidth={2.6} aria-hidden="true" />
                  {rule}
                </li>
              ))}
            </ul>
          </div>

          <div className="rounded-[1.125rem] border border-destructive/25 bg-destructive/[0.05] p-6">
            <p className="font-mono-ui text-[0.72rem] font-medium uppercase tracking-[0.18em] text-destructive">
              Don&rsquo;t
            </p>
            <ul className="mt-4 flex flex-col gap-3">
              {BRAND_RULES.donts.map((rule) => (
                <li key={rule} className="flex gap-2.5 text-[0.9rem] leading-relaxed text-[hsl(var(--text-secondary))]">
                  <span
                    className="mt-[0.45rem] h-1 w-2.5 shrink-0 rounded-full bg-destructive"
                    aria-hidden="true"
                  />
                  {rule}
                </li>
              ))}
            </ul>
          </div>
        </div>
      </section>
    </>
  );
};

export default Brand;
