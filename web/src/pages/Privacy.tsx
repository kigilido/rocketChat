import { Link } from "react-router-dom";

import Placeholder from "@/components/Placeholder";
import Seo from "@/components/Seo";
import { Bullets, Callout, KeyValue, LegalPage, LegalSection, P, Strong } from "@/components/legal";
import { CANONICAL, LEGAL_BUSINESS_NAME, SITE, SUPPORT_EMAIL } from "@/config/site";

const Privacy = () => {
  return (
    <>
      <Seo
        title="Privacy Policy — Rocket Chat"
        description="How the Rocket Chat iOS application collects, uses, protects and discloses information, including SMS verification and mobile information consent practices."
        canonical={CANONICAL.privacy}
      />

      <LegalPage title="Rocket Chat Privacy Policy" effectiveDate={SITE.effectiveDate}>
        <LegalSection id="introduction" heading="Introduction">
          <P>
            Rocket Chat (&ldquo;Rocket Chat,&rdquo; &ldquo;we,&rdquo; &ldquo;our,&rdquo; or &ldquo;us&rdquo;) respects
            your privacy. This Privacy Policy explains how information is collected, used, protected, and disclosed when
            you use the Rocket Chat mobile application, website, and related services.
          </P>
        </LegalSection>

        <LegalSection id="information-we-collect" heading="Information We Collect">
          <P>Depending on how you use Rocket Chat, we may collect:</P>
          <Bullets
            items={[
              "Mobile phone number",
              "Account and profile information",
              "Information that you voluntarily provide through the application",
              "Device and technical information",
              "Security and authentication information",
              "Usage information needed to operate and protect the service",
            ]}
          />
        </LegalSection>

        <LegalSection id="how-we-use-information" heading="How We Use Information">
          <P>We may use information to:</P>
          <Bullets
            items={[
              "Create and maintain user accounts",
              "Verify mobile phone numbers",
              "Authenticate users",
              "Send one-time passcodes and verification codes",
              "Protect accounts from unauthorized access",
              "Prevent fraud and abuse",
              "Operate and maintain Rocket Chat",
              "Provide customer support",
              "Improve security, reliability, and functionality",
            ]}
          />
        </LegalSection>

        <LegalSection id="sms-verification" heading="SMS Verification">
          <P>
            Rocket Chat may use SMS messages to verify a user&rsquo;s mobile phone number and authenticate account
            access.
          </P>
          <P>
            When a user enters a mobile phone number and requests a verification code, the user consents to receive an
            SMS containing a one-time passcode or verification code.
          </P>
          <P>These SMS messages are transactional and security-related.</P>
          <P>
            Rocket Chat does not use the SMS verification program to send marketing or promotional messages.
          </P>
          <P>
            <Strong>Message frequency:</Strong> One message per verification request. Additional messages may be sent
            when the user requests another verification code.
          </P>
          <Callout>Message and data rates may apply.</Callout>
        </LegalSection>

        <LegalSection id="mobile-information-consent" heading="Mobile Information and Messaging Consent">
          <P>Rocket Chat does not sell or rent mobile phone numbers.</P>
          <Callout>
            Mobile information, including mobile phone numbers and SMS opt-in or messaging consent information, will not
            be shared with third parties or affiliates for marketing or promotional purposes.
          </Callout>
          <P>
            Text messaging originator opt-in data and consent will not be shared with third parties for marketing
            purposes.
          </P>
          <P>
            We may use service providers strictly as necessary to operate our services, including providers that perform
            functions such as SMS delivery, authentication, hosting, security, analytics, and customer support.
          </P>
          <P>
            Service providers may process limited information only as necessary to perform services on our behalf and
            subject to applicable privacy and security obligations.
          </P>
        </LegalSection>

        <LegalSection id="sms-service-providers" heading="SMS Service Providers">
          <P>
            Rocket Chat may use third-party communications infrastructure, including Twilio or similar service
            providers, to deliver requested authentication and verification messages.
          </P>
          <P>
            When necessary to deliver a verification SMS, information such as the recipient&rsquo;s mobile phone number
            may be processed by the communications provider solely for the purpose of providing the requested service.
          </P>
        </LegalSection>

        <LegalSection id="how-we-share-information" heading="How We Share Information">
          <P>We may disclose limited information:</P>
          <Bullets
            items={[
              "To service providers necessary to operate Rocket Chat",
              "To comply with applicable law, legal process, or lawful government requests",
              "To protect the rights, safety, security, or integrity of Rocket Chat, our users, or others",
              "In connection with a legitimate business transaction such as a merger, acquisition, or sale, subject to applicable law",
            ]}
          />
          <P>
            Regardless of the above, mobile phone information and SMS opt-in consent information will not be shared with
            third parties or affiliates for marketing or promotional purposes.
          </P>
        </LegalSection>

        <LegalSection id="data-security" heading="Data Security">
          <P>
            We use reasonable administrative, technical, and organizational safeguards designed to protect personal
            information against unauthorized access, alteration, disclosure, or destruction.
          </P>
          <P>No electronic transmission or storage system can be guaranteed to be completely secure.</P>
        </LegalSection>

        <LegalSection id="data-retention" heading="Data Retention">
          <P>
            We retain personal information for only as long as reasonably necessary for the purposes described in this
            Privacy Policy, including operating our services, complying with legal obligations, resolving disputes,
            preventing fraud, and enforcing agreements.
          </P>
        </LegalSection>

        <LegalSection id="user-choices-and-rights" heading="User Choices and Rights">
          <P>
            Users may contact Rocket Chat regarding access, correction, or deletion of their personal information where
            applicable.
          </P>
          <P>
            Users may choose not to provide a mobile phone number; however, features requiring phone-number verification
            may then be unavailable.
          </P>
        </LegalSection>

        <LegalSection id="childrens-privacy" heading="Children's Privacy">
          <P>
            Rocket Chat is not intended for individuals under 17 years of age, and we do not knowingly collect personal
            information from anyone under 17.
          </P>
          <P>
            Rocket Chat includes anonymous conversations with other users, which is why this threshold is set at 17
            rather than 13.
          </P>
          <P>
            If we become aware that we have collected personal information from an individual under 17, we will take
            reasonable steps to delete that information.
          </P>
        </LegalSection>

        <LegalSection id="changes" heading="Changes to This Privacy Policy">
          <P>
            We may update this Privacy Policy periodically. Any updated policy will be posted on this page with a
            revised effective date.
          </P>
        </LegalSection>

        <LegalSection id="contact-us" heading="Contact Us">
          <P>
            For questions regarding this Privacy Policy or Rocket Chat&rsquo;s privacy practices, contact:
          </P>
          <KeyValue
            items={[
              { label: "Operator", value: <Placeholder value={LEGAL_BUSINESS_NAME} /> },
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
            to={SITE.paths.terms}
            className="font-medium text-lime underline decoration-lime/35 underline-offset-4 transition hover:decoration-lime"
          >
            Terms &amp; Conditions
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

export default Privacy;
