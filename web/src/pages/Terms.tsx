import { Link } from "react-router-dom";

import Placeholder from "@/components/Placeholder";
import Seo from "@/components/Seo";
import { Bullets, Callout, KeyValue, LegalPage, LegalSection, P, Strong } from "@/components/legal";
import { CANONICAL, LEGAL_BUSINESS_NAME, SITE, SUPPORT_EMAIL } from "@/config/site";

const Terms = () => {
  return (
    <>
      <Seo
        title="Terms & Conditions — Rocket Chat"
        description="The Terms & Conditions governing use of the Rocket Chat iOS application, including account registration, the SMS verification program, acceptable use and liability."
        canonical={CANONICAL.terms}
      />

      <LegalPage title="Rocket Chat Terms &amp; Conditions" effectiveDate={SITE.effectiveDate}>
        <LegalSection id="acceptance-of-terms" heading="Acceptance of Terms">
          <P>
            These Terms &amp; Conditions govern your use of the Rocket Chat mobile application, website, and related
            services.
          </P>
          <P>By accessing or using Rocket Chat, you agree to these Terms &amp; Conditions.</P>
        </LegalSection>

        <LegalSection id="account-registration" heading="Account Registration">
          <P>
            Certain Rocket Chat features may require you to create an account and verify a mobile phone number.
          </P>
          <P>
            You agree to provide accurate information and to maintain the security of your account and authentication
            credentials.
          </P>
        </LegalSection>

        <LegalSection id="sms-verification-program" heading="SMS Verification Program">
          <P>Rocket Chat uses SMS messages for account verification, authentication, and security.</P>
          <P>
            When you enter your phone number and request a verification code, you consent to receive an SMS containing a
            one-time passcode or security verification code from Rocket Chat.
          </P>
          <P>
            <Strong>Message frequency:</Strong> One message per verification request. Additional messages may be sent
            when you request another verification code.
          </P>
          <Callout>Message and data rates may apply.</Callout>
          <P>Your mobile carrier is not responsible for delayed or undelivered messages.</P>
          <P>
            Rocket Chat&rsquo;s verification SMS messages are transactional and security-related and are not used for
            marketing or promotional purposes.
          </P>
          <P>
            Consent to receive an authentication message is used only for the verification request initiated by the user.
          </P>
        </LegalSection>

        <LegalSection id="stopping-messages" heading="Stopping Messages">
          <P>
            Because Rocket Chat&rsquo;s SMS program is used for user-requested authentication codes rather than recurring
            marketing messages, users can stop receiving verification messages by not requesting additional verification
            codes.
          </P>
          <P>
            Where supported by the messaging service or carrier, standard SMS commands such as{" "}
            <span className="font-mono-ui text-[0.9em] font-semibold text-foreground">STOP</span> may also prevent
            further messages from the sending number.
          </P>
          <P>If a user needs assistance regarding SMS verification, they may contact:</P>
          <KeyValue items={[{ label: "Email", value: <Placeholder value={SUPPORT_EMAIL} /> }]} />
        </LegalSection>

        <LegalSection id="privacy" heading="Privacy">
          <P>Use of Rocket Chat is also governed by our Privacy Policy:</P>
          <P>
            <Link
              to={SITE.paths.privacy}
              className="font-medium text-lime underline decoration-lime/35 underline-offset-4 transition hover:decoration-lime"
            >
              {CANONICAL.privacy}
            </Link>
          </P>
        </LegalSection>

        <LegalSection id="acceptable-use" heading="Acceptable Use">
          <P>Users may not use Rocket Chat to:</P>
          <Bullets
            items={[
              "Violate applicable laws or regulations",
              "Interfere with the security or operation of the service",
              "Attempt unauthorized access to another user's account",
              "Abuse authentication or verification systems",
              "Use the service for fraudulent or malicious purposes",
            ]}
          />
        </LegalSection>

        <LegalSection id="availability" heading="Availability">
          <P>We may modify, suspend, or discontinue portions of Rocket Chat when reasonably necessary.</P>
          <P>We do not guarantee uninterrupted or error-free availability of the service.</P>
        </LegalSection>

        <LegalSection id="disclaimer" heading="Disclaimer">
          <P>
            Rocket Chat is provided on an &ldquo;as available&rdquo; basis to the extent permitted by applicable law.
          </P>
        </LegalSection>

        <LegalSection id="limitation-of-liability" heading="Limitation of Liability">
          <P>
            To the maximum extent permitted by applicable law, Rocket Chat and its operator will not be liable for
            indirect, incidental, special, consequential, or punitive damages resulting from the use or inability to use
            the service.
          </P>
        </LegalSection>

        <LegalSection id="changes" heading="Changes to These Terms">
          <P>
            We may update these Terms &amp; Conditions periodically. Updated terms will be posted on this page with a
            revised effective date.
          </P>
        </LegalSection>

        <LegalSection id="contact" heading="Contact">
          <P>
            <Strong>Rocket Chat</Strong>
          </P>
          <KeyValue
            items={[
              { label: "Operated by", value: <Placeholder value={LEGAL_BUSINESS_NAME} /> },
              { label: "Email", value: <Placeholder value={SUPPORT_EMAIL} /> },
              {
                label: "Website",
                value: (
                  <Link
                    to={SITE.paths.overview}
                    className="text-lime underline decoration-lime/35 underline-offset-4 transition hover:decoration-lime"
                  >
                    {CANONICAL.overview}
                  </Link>
                ),
              },
            ]}
          />
        </LegalSection>

        <div className="mt-12 flex flex-wrap items-center gap-3 border-t border-white/[0.07] pt-7 text-[0.9rem]">
          <span className="text-[hsl(var(--text-tertiary))]">Also see:</span>
          <Link
            to={SITE.paths.privacy}
            className="font-medium text-lime underline decoration-lime/35 underline-offset-4 transition hover:decoration-lime"
          >
            Privacy Policy
          </Link>
          <span aria-hidden="true" className="text-white/20">
            |
          </span>
          <Link
            to={SITE.paths.overview}
            className="font-medium text-lime underline decoration-lime/35 underline-offset-4 transition hover:decoration-lime"
          >
            Rocket Chat overview
          </Link>
        </div>
      </LegalPage>
    </>
  );
};

export default Terms;
