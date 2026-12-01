import { ArrowRight, KeyRound, Mail, MessageSquareLock, ShieldCheck, Smartphone } from "lucide-react";
import type { ReactNode } from "react";
import { Link } from "react-router-dom";

import Placeholder from "@/components/Placeholder";
import Seo from "@/components/Seo";
import { CANONICAL, IN_APP_DISCLOSURE, LEGAL_BUSINESS_NAME, SITE, SUPPORT_EMAIL } from "@/config/site";

const Section = ({ id, children }: { id: string; children: ReactNode }) => (
  <section id={id} className="container max-w-[58rem] scroll-mt-24 pt-14 sm:pt-20">
    {children}
  </section>
);

const Eyebrow = ({ children }: { children: ReactNode }) => (
  <p className="font-mono-ui text-[0.7rem] font-medium uppercase tracking-[0.22em] text-lime">{children}</p>
);

const Panel = ({ children, className = "" }: { children: ReactNode; className?: string }) => (
  <div className={`rounded-3xl border border-white/[0.08] bg-surface p-6 sm:p-8 ${className}`}>{children}</div>
);

const LegalLinks = () => (
  <p className="flex flex-wrap items-center gap-2.5 text-[0.9rem]">
    <Link to={SITE.paths.privacy} className="font-medium text-lime underline decoration-lime/35 underline-offset-4 transition hover:decoration-lime">
      Privacy Policy
    </Link>
    <span aria-hidden="true" className="text-white/20">
      |
    </span>
    <Link to={SITE.paths.terms} className="font-medium text-lime underline decoration-lime/35 underline-offset-4 transition hover:decoration-lime">
      Terms &amp; Conditions
    </Link>
  </p>
);

const RocketChatPage = () => {
  return (
    <>
      <Seo
        title="Rocket Chat — Secure mobile communication made simple"
        description="Rocket Chat is an iOS application that verifies users by phone number using one-time SMS passcodes. Read the SMS verification disclosures, Privacy Policy and Terms & Conditions."
        canonical={CANONICAL.overview}
      />

      {/* Hero */}
      <div className="relative overflow-hidden">
        <div aria-hidden="true" className="pointer-events-none absolute inset-0">
          <div className="absolute inset-0 bg-scanner-grid mask-fade-b opacity-70" />
          <div className="absolute -top-40 left-1/2 h-[30rem] w-[46rem] -translate-x-1/2 rounded-full bg-lime/[0.10] blur-[110px]" />
          <div className="absolute -top-16 right-[8%] h-[20rem] w-[20rem] rounded-full bg-cyan/[0.09] blur-[100px]" />
          <div className="absolute left-0 top-24 h-px w-full animate-scan-sweep bg-gradient-to-r from-transparent via-lime/45 to-transparent" />
        </div>

        <div className="container relative max-w-[58rem] pb-4 pt-16 sm:pt-24">
          <div className="animate-rise-in">
            <span className="inline-flex items-center gap-2 rounded-full border border-white/[0.09] bg-surface/70 px-3.5 py-1.5 backdrop-blur">
              <Smartphone className="h-3.5 w-3.5 text-lime" strokeWidth={2.2} />
              <span className="font-mono-ui text-[0.7rem] font-medium uppercase tracking-[0.18em] text-muted-foreground">
                {SITE.platform} Application
              </span>
            </span>

            <h1 className="mt-7 text-[2.9rem] font-bold leading-[0.98] tracking-[-0.035em] text-foreground sm:text-[4.2rem] lg:text-[4.75rem]">
              Rocket <span className="text-gradient-accent">Chat</span>
            </h1>

            <p className="mt-5 max-w-2xl text-[1.15rem] font-medium leading-snug tracking-[-0.015em] text-foreground/90 sm:text-[1.35rem]">
              Secure mobile communication made simple.
            </p>

            <div className="mt-6 max-w-2xl space-y-4">
              <p className="text-[1rem] leading-[1.7] text-muted-foreground">
                Rocket Chat is an {SITE.platform} mobile application that allows users to create an account and securely
                access the application using phone-number verification.
              </p>
              <p className="text-[1rem] leading-[1.7] text-muted-foreground">
                Users may be asked to verify ownership of their mobile phone number by receiving a one-time verification
                code by SMS.
              </p>
            </div>

            <div className="mt-9 flex flex-col gap-3 sm:flex-row">
              <Link
                to={SITE.paths.privacy}
                className="group inline-flex h-12 items-center justify-center gap-2 rounded-full bg-gradient-accent px-7 text-[0.95rem] font-semibold text-background shadow-[0_0_28px_-8px_hsl(var(--lime)/0.7)] transition-transform active:scale-[0.98]"
              >
                Privacy Policy
                <ArrowRight className="h-4 w-4 transition-transform group-hover:translate-x-0.5" strokeWidth={2.5} />
              </Link>
              <Link
                to={SITE.paths.terms}
                className="group inline-flex h-12 items-center justify-center gap-2 rounded-full border border-white/[0.14] bg-surface-elevated px-7 text-[0.95rem] font-semibold text-foreground transition-colors hover:border-lime/40 active:scale-[0.98]"
              >
                Terms &amp; Conditions
                <ArrowRight className="h-4 w-4 transition-transform group-hover:translate-x-0.5" strokeWidth={2.5} />
              </Link>
            </div>
          </div>
        </div>
      </div>

      {/* Phone Number Verification */}
      <Section id="phone-number-verification">
        <Eyebrow>SMS Verification</Eyebrow>
        <h2 className="mt-3 text-[1.85rem] font-bold leading-[1.12] tracking-[-0.025em] text-foreground sm:text-[2.3rem]">
          Phone Number Verification
        </h2>

        <div className="mt-7 space-y-4">
          <p className="text-[1rem] leading-[1.72] text-muted-foreground">
            Rocket Chat uses SMS verification to help verify user phone numbers and protect account access.
          </p>
          <p className="text-[1rem] leading-[1.72] text-muted-foreground">
            When a user enters their mobile phone number and selects{" "}
            <strong className="font-semibold text-foreground">Send Verification Code</strong>, Rocket Chat sends a
            one-time passcode (OTP) to the phone number provided.
          </p>
          <p className="text-[1rem] leading-[1.72] text-muted-foreground">
            SMS messages are used only for account verification, authentication, and account-security purposes. Rocket
            Chat does not send marketing or promotional SMS messages as part of this verification service.
          </p>
        </div>

        <div className="mt-8 grid gap-4 sm:grid-cols-2">
          <Panel>
            <MessageSquareLock className="h-5 w-5 text-lime" strokeWidth={2.1} />
            <h3 className="mt-4 text-[1rem] font-semibold text-foreground">Message frequency</h3>
            <p className="mt-2 text-[0.925rem] leading-[1.65] text-muted-foreground">
              One message per verification request. Additional messages may be sent when a user requests another
              verification code.
            </p>
          </Panel>
          <Panel className="border-lime/25 bg-lime/[0.06]">
            <ShieldCheck className="h-5 w-5 text-lime" strokeWidth={2.1} />
            <h3 className="mt-4 text-[1rem] font-semibold text-foreground">Rates</h3>
            <p className="mt-2 text-[0.925rem] font-medium leading-[1.65] text-foreground">
              Message and data rates may apply.
            </p>
          </Panel>
        </div>

        <div className="mt-6">
          <LegalLinks />
        </div>
      </Section>

      {/* How SMS Consent Works */}
      <Section id="how-sms-consent-works">
        <Eyebrow>Consent</Eyebrow>
        <h2 className="mt-3 text-[1.85rem] font-bold leading-[1.12] tracking-[-0.025em] text-foreground sm:text-[2.3rem]">
          How SMS Consent Works
        </h2>

        <div className="mt-8 space-y-3.5">
          {[
            {
              icon: Smartphone,
              title: "The user provides their number",
              body: "Users voluntarily provide their mobile phone number inside the Rocket Chat iOS application.",
            },
            {
              icon: KeyRound,
              title: "The user takes an affirmative action",
              body: "Before a verification SMS is sent, the user takes an affirmative action by selecting a button such as Send Verification Code or Continue.",
            },
          ].map((step, index) => (
            <div key={step.title} className="flex gap-4 rounded-3xl border border-white/[0.08] bg-surface p-5 sm:p-6">
              <div className="flex shrink-0 flex-col items-center gap-2">
                <span className="grid h-9 w-9 place-items-center rounded-xl bg-lime/[0.13]">
                  <step.icon className="h-[1.05rem] w-[1.05rem] text-lime" strokeWidth={2.2} />
                </span>
                <span className="font-mono-ui text-[0.7rem] text-[hsl(var(--text-tertiary))]">0{index + 1}</span>
              </div>
              <div>
                <h3 className="text-[1rem] font-semibold leading-snug text-foreground">{step.title}</h3>
                <p className="mt-1.5 text-[0.94rem] leading-[1.65] text-muted-foreground">{step.body}</p>
              </div>
            </div>
          ))}
        </div>

        <div className="mt-7">
          <p className="text-[0.94rem] leading-[1.7] text-muted-foreground">
            The application displays this disclosure near that button:
          </p>
          <blockquote className="mt-3.5 rounded-3xl border border-lime/25 bg-lime/[0.06] p-6">
            <p className="font-mono-ui text-[0.9rem] leading-[1.75] text-foreground">&ldquo;{IN_APP_DISCLOSURE}&rdquo;</p>
          </blockquote>
        </div>

        <div className="mt-7 space-y-4">
          <div>
            <p className="text-[0.94rem] leading-[1.7] text-muted-foreground">The disclosure links to:</p>
            <div className="mt-2.5">
              <LegalLinks />
            </div>
          </div>
          <p className="rounded-2xl border border-white/[0.08] bg-surface px-5 py-4 text-[0.94rem] font-medium leading-[1.65] text-foreground">
            Users do not opt in to marketing messages by requesting an authentication code.
          </p>
        </div>
      </Section>

      {/* Contact */}
      <Section id="contact">
        <Eyebrow>Contact</Eyebrow>
        <h2 className="mt-3 text-[1.85rem] font-bold leading-[1.12] tracking-[-0.025em] text-foreground sm:text-[2.3rem]">
          Contact Rocket Chat
        </h2>

        <Panel className="mt-7">
          <p className="text-[0.985rem] leading-[1.7] text-muted-foreground">
            For privacy, account, or service questions, contact:
          </p>

          <dl className="mt-6 space-y-5">
            <div>
              <dt className="flex items-center gap-2 text-[0.78rem] font-medium uppercase tracking-[0.14em] text-[hsl(var(--text-tertiary))]">
                <Mail className="h-3.5 w-3.5" strokeWidth={2.2} />
                Email
              </dt>
              <dd className="mt-2 text-[1.05rem] font-semibold text-foreground">
                <Placeholder value={SUPPORT_EMAIL} />
              </dd>
            </div>
            <div className="h-px w-full bg-white/[0.07]" />
            <div>
              <dt className="text-[0.78rem] font-medium uppercase tracking-[0.14em] text-[hsl(var(--text-tertiary))]">
                Operated by
              </dt>
              <dd className="mt-2 text-[1.05rem] font-semibold text-foreground">
                <Placeholder value={LEGAL_BUSINESS_NAME} />
              </dd>
            </div>
          </dl>
        </Panel>

        <p className="mt-6 text-[0.875rem] leading-relaxed text-[hsl(var(--text-tertiary))]">
          This website is the official public website for the Rocket Chat {SITE.platform} application.
        </p>
      </Section>
    </>
  );
};

export default RocketChatPage;
