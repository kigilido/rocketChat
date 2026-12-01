import { Rocket } from "lucide-react";
import type { ReactNode } from "react";
import { Link } from "react-router-dom";

import { NavLink } from "@/components/NavLink";
import Placeholder from "@/components/Placeholder";
import { LEGAL_BUSINESS_NAME, SITE } from "@/config/site";

const NAV_ITEMS = [
  { to: SITE.paths.overview, label: "Overview" },
  { to: SITE.paths.privacy, label: "Privacy Policy" },
  { to: SITE.paths.terms, label: "Terms" },
] as const;

interface SiteLayoutProps {
  children: ReactNode;
}

/**
 * Shared chrome for every public page: a sticky header that names the
 * application, links between all three pages, and a common footer.
 */
const SiteLayout = ({ children }: SiteLayoutProps) => {
  return (
    <div className="flex min-h-screen flex-col bg-background">
      <a
        href="#main"
        className="sr-only focus:not-sr-only focus:absolute focus:left-4 focus:top-4 focus:z-50 focus:rounded-lg focus:bg-lime focus:px-4 focus:py-2 focus:text-sm focus:font-semibold focus:text-background"
      >
        Skip to content
      </a>

      <header className="sticky top-0 z-40 border-b border-white/[0.07] bg-background/80 backdrop-blur-xl">
        <div className="container flex h-16 items-center justify-between gap-4 sm:h-[4.5rem]">
          <Link
            to={SITE.paths.overview}
            className="group flex shrink-0 items-center gap-2.5 rounded-lg"
            aria-label={`${SITE.appName} — overview`}
          >
            <span className="grid h-8 w-8 place-items-center rounded-[0.6rem] bg-gradient-accent shadow-[0_0_20px_-4px_hsl(var(--lime)/0.6)]">
              <Rocket className="h-[1.05rem] w-[1.05rem] text-background" strokeWidth={2.4} />
            </span>
            <span className="text-[0.975rem] font-semibold tracking-[-0.01em] text-foreground">{SITE.appName}</span>
          </Link>

          <nav aria-label="Primary" className="flex items-center gap-1 sm:gap-1.5">
            {NAV_ITEMS.map((item) => (
              <NavLink
                key={item.to}
                to={item.to}
                className="rounded-full px-2.5 py-1.5 text-[0.8rem] font-medium text-muted-foreground transition-colors hover:text-foreground sm:px-3.5 sm:text-[0.875rem]"
                activeClassName="bg-lime/[0.13] text-lime hover:text-lime"
              >
                <span className="sm:hidden">{item.label === "Privacy Policy" ? "Privacy" : item.label}</span>
                <span className="hidden sm:inline">{item.label}</span>
              </NavLink>
            ))}
          </nav>
        </div>
      </header>

      <main id="main" className="flex-1">
        {children}
      </main>

      <footer className="mt-20 border-t border-white/[0.07] bg-surface/40">
        <div className="container flex flex-col items-center gap-5 py-12 text-center sm:py-14">
          <div className="flex items-center gap-2.5">
            <span className="grid h-7 w-7 place-items-center rounded-[0.5rem] bg-gradient-accent">
              <Rocket className="h-3.5 w-3.5 text-background" strokeWidth={2.4} />
            </span>
            <span className="text-[0.95rem] font-semibold text-foreground">{SITE.appName}</span>
          </div>

          <nav aria-label="Footer" className="flex items-center gap-3 text-sm">
            <Link to={SITE.paths.privacy} className="text-muted-foreground transition-colors hover:text-lime">
              Privacy Policy
            </Link>
            <span aria-hidden="true" className="text-white/15">
              |
            </span>
            <Link to={SITE.paths.terms} className="text-muted-foreground transition-colors hover:text-lime">
              Terms &amp; Conditions
            </Link>
          </nav>

          <p className="text-[0.8rem] leading-relaxed text-[hsl(var(--text-tertiary))]">
            &copy; {SITE.copyrightYear} <Placeholder value={LEGAL_BUSINESS_NAME} />. All rights reserved.
          </p>

          <p className="max-w-md text-[0.75rem] leading-relaxed text-[hsl(var(--text-tertiary))]">
            {SITE.appName} is an {SITE.platform} application published at {SITE.origin}.
          </p>
        </div>
      </footer>
    </div>
  );
};

export default SiteLayout;
