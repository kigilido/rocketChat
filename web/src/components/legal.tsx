import type { ReactNode } from "react";

import { cn } from "@/lib/utils";

/**
 * Narrow reading column used by the Privacy Policy and Terms pages. Compliance
 * reviewers scan rather than read, so headings stay prominent and line length
 * stays short.
 */
export const LegalPage = ({
  title,
  effectiveDate,
  intro,
  children,
}: {
  title: string;
  effectiveDate: string;
  intro?: ReactNode;
  children: ReactNode;
}) => (
  <article className="container max-w-[46rem] pb-4 pt-12 sm:pt-16">
    <header className="animate-rise-in">
      <p className="font-mono-ui text-[0.7rem] font-medium uppercase tracking-[0.22em] text-lime">Legal</p>
      <h1 className="mt-3 text-[2.05rem] font-bold leading-[1.1] tracking-[-0.025em] text-foreground sm:text-[2.6rem]">
        {title}
      </h1>
      <p className="mt-4 inline-flex flex-wrap items-center gap-x-2 rounded-full border border-white/[0.08] bg-surface px-3.5 py-1.5 text-[0.8rem] text-muted-foreground">
        <span className="font-medium text-foreground">Effective Date:</span>
        <span className="font-mono-ui">{effectiveDate}</span>
      </p>
      <div className="mt-7 h-px w-full hairline-accent" />
      {intro ? <div className="mt-7 space-y-4">{intro}</div> : null}
    </header>

    <div className="mt-2">{children}</div>
  </article>
);

export const LegalSection = ({ id, heading, children }: { id: string; heading: string; children: ReactNode }) => (
  <section id={id} className="mt-11 scroll-mt-24">
    <h2 className="text-[1.2rem] font-semibold leading-snug tracking-[-0.015em] text-foreground sm:text-[1.3rem]">
      {heading}
    </h2>
    <div className="mt-3.5 space-y-4">{children}</div>
  </section>
);

export const P = ({ children, className }: { children: ReactNode; className?: string }) => (
  <p className={cn("text-[0.955rem] leading-[1.72] text-muted-foreground", className)}>{children}</p>
);

export const Strong = ({ children }: { children: ReactNode }) => (
  <strong className="font-semibold text-foreground">{children}</strong>
);

export const Bullets = ({ items }: { items: ReactNode[] }) => (
  <ul className="space-y-2.5">
    {items.map((item, index) => (
      <li key={index} className="flex gap-3 text-[0.955rem] leading-[1.72] text-muted-foreground">
        <span aria-hidden="true" className="mt-[0.62rem] h-[5px] w-[5px] shrink-0 rounded-full bg-lime/70" />
        <span>{item}</span>
      </li>
    ))}
  </ul>
);

/** Emphasised compliance statement that reviewers look for specifically. */
export const Callout = ({ children }: { children: ReactNode }) => (
  <div className="rounded-2xl border border-lime/25 bg-lime/[0.06] p-5">
    <p className="text-[0.955rem] font-medium leading-[1.7] text-foreground">{children}</p>
  </div>
);

export const KeyValue = ({ items }: { items: { label: string; value: ReactNode }[] }) => (
  <dl className="space-y-3 rounded-2xl border border-white/[0.08] bg-surface p-5">
    {items.map((item) => (
      <div key={item.label} className="flex flex-col gap-1 sm:flex-row sm:gap-3">
        <dt className="shrink-0 text-[0.955rem] font-semibold text-foreground sm:w-[7.5rem]">{item.label}</dt>
        <dd className="text-[0.955rem] leading-relaxed text-muted-foreground">{item.value}</dd>
      </div>
    ))}
  </dl>
);
