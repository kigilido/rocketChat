import { useEffect } from "react";
import { Link, useLocation } from "react-router-dom";

import Seo from "@/components/Seo";
import { CANONICAL, SITE } from "@/config/site";

const NotFound = () => {
  const location = useLocation();

  useEffect(() => {
    console.error("404: no route for path", location.pathname);
  }, [location.pathname]);

  return (
    <>
      <Seo
        title="Page not found — Rocket Chat"
        description="This page does not exist on the Rocket Chat website."
        canonical={CANONICAL.overview}
      />

      <div className="container flex max-w-[34rem] flex-col items-center py-24 text-center sm:py-32">
        <p className="font-mono-ui text-[0.7rem] font-medium uppercase tracking-[0.22em] text-lime">Error 404</p>
        <h1 className="mt-4 text-[2.1rem] font-bold tracking-[-0.03em] text-foreground sm:text-[2.6rem]">
          Page not found
        </h1>
        <p className="mt-4 text-[0.98rem] leading-relaxed text-muted-foreground">
          The page you were looking for isn&rsquo;t here. These are the pages on this site:
        </p>

        <div className="mt-8 flex w-full flex-col gap-2.5">
          {[
            { to: SITE.paths.overview, label: "Rocket Chat overview" },
            { to: SITE.paths.privacy, label: "Privacy Policy" },
            { to: SITE.paths.terms, label: "Terms & Conditions" },
          ].map((item) => (
            <Link
              key={item.to}
              to={item.to}
              className="flex items-center justify-between rounded-2xl border border-white/[0.08] bg-surface px-5 py-4 text-left text-[0.95rem] font-medium text-foreground transition-colors hover:border-lime/40"
            >
              {item.label}
              <span className="font-mono-ui text-[0.78rem] text-[hsl(var(--text-tertiary))]">{item.to}</span>
            </Link>
          ))}
        </div>
      </div>
    </>
  );
};

export default NotFound;
