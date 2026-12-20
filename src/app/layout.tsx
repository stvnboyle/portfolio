import type { Metadata, Viewport } from "next";
import { GeistMono } from "geist/font/mono";
import { GeistSans } from "geist/font/sans";
import { profile } from "@/data/profile";
import { themeBootScript } from "@/lib/theme";
import "./globals.css";

const title = profile.name;
const description = `${profile.roles.join(", ")} in ${profile.location}. ${profile.tagline}`;

export const metadata: Metadata = {
  // Resolves relative URLs in metadata (Open Graph, canonical) against the real domain.
  metadataBase: new URL(profile.site),
  title,
  description,
  applicationName: "Steven Boyle",
  authors: [{ name: profile.fullName }],
  keywords: [
    "Steven Boyle",
    "Tech Lead",
    "Engineering Manager",
    "TypeScript",
    "React",
    "Next.js",
    "Newcastle upon Tyne",
    "agentic engineering",
  ],
  alternates: { canonical: "/" },
  openGraph: {
    title,
    description,
    url: "/",
    type: "profile",
    locale: "en_GB",
    siteName: profile.fullName,
  },
  twitter: { card: "summary_large_image", title, description },
  robots: { index: true, follow: true },
};

export const viewport: Viewport = {
  // Mirrors --bg in globals.css; lib/theme.ts updates it when the theme changes.
  themeColor: "#0a0a0b",
  colorScheme: "dark light",
  width: "device-width",
  initialScale: 1,
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    // The theme (data-theme) is set by the boot script before React hydrates, so it won't match the server HTML.
    <html lang="en-GB" className={`${GeistMono.variable} ${GeistSans.variable}`} suppressHydrationWarning>
      <head>
        <script dangerouslySetInnerHTML={{ __html: themeBootScript }} />
      </head>
      <body>
        <a className="skip-link" href="#top">
          Skip to content
        </a>
        {children}
        <script
          type="application/ld+json"
          // Structured data so search engines read the page as a person, not a toy.
          dangerouslySetInnerHTML={{
            __html: JSON.stringify({
              "@context": "https://schema.org",
              "@type": "Person",
              name: profile.fullName,
              url: profile.site,
              jobTitle: profile.roles.join(" / "),
              email: `mailto:${profile.email}`,
              address: { "@type": "PostalAddress", addressLocality: profile.location },
              sameAs: [profile.links.github, profile.links.linkedin, profile.links.medium],
              description: profile.intro,
            }),
          }}
        />
      </body>
    </html>
  );
}
