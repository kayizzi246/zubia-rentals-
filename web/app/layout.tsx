import type { Metadata } from "next";
import { Geist, Host_Grotesk, Inter } from "next/font/google";
import { Toaster } from "@/components/ui/sonner";
import "./globals.css";

/*
  Three families, each with one job. All three are variable fonts, so
  each is a single file covering every weight rather than one file per
  weight — which is the only reason loading three is affordable.

  Where each is used is set in globals.css, not here: see the @theme
  inline block and the .zb-ui / .zb-dash scopes.
*/

// Geist: headings and the wordmark.
const geist = Geist({
  variable: "--font-geist-sans",
  subsets: ["latin"],
});

// Host Grotesk: body copy, and headings inside the dashboards.
const hostGrotesk = Host_Grotesk({
  variable: "--font-host",
  subsets: ["latin"],
});

// Inter: the map search, the results list and the footer.
const inter = Inter({
  variable: "--font-inter",
  subsets: ["latin"],
});

export const metadata: Metadata = {
  title: "Zubia: homes and land in Uganda",
  description:
    "Buy, rent or find land across Kampala, Wakiso, Entebbe and Mukono.",
  applicationName: "Zubia",
  // app/icon.svg, app/apple-icon.png and app/opengraph-image.png are picked
  // up automatically by the file conventions; this sets the sharing text.
  openGraph: {
    title: "Zubia: homes and land in Uganda",
    description:
      "Buy, rent or find land across Kampala, Wakiso, Entebbe and Mukono.",
    siteName: "Zubia",
    type: "website",
  },
};

// The public site's header and footer live in app/(site)/layout.tsx,
// and the admin has its own layout in app/admin.
export default function RootLayout({ children, modal }: LayoutProps<"/">) {
  return (
    <html
      lang="en"
      className={`${geist.variable} ${hostGrotesk.variable} ${inter.variable} h-full antialiased`}
    >
      <body className="flex min-h-full flex-col font-sans">
        {children}
        {/* Listing pop-up (app/@modal), shown over whatever page is open. */}
        {modal}
        <Toaster richColors position="top-center" />
      </body>
    </html>
  );
}
