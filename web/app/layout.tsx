import type { Metadata } from "next";
import { Geist } from "next/font/google";
import { Toaster } from "@/components/ui/sonner";
import "./globals.css";

/*
  One family, one file.

  Geist is variable, so a single download covers every weight from the
  nav at 600 to the price at 900. It replaced three faces — Geist,
  Host Grotesk and Inter — which between them needed three downloads
  and a scope class to keep straight.

  Where it is used is set in globals.css, not here.
*/

// Geist: everything.
const geist = Geist({
  variable: "--font-geist-sans",
  subsets: ["latin"],
});



export const metadata: Metadata = {
  title: "Zubia: homes and land in Uganda",
  description:
    "Buy, rent or find land across Kampala, Wakiso, Entebbe and Mukono.",
  applicationName: "Zubia Rentals",
  // app/icon.svg, app/apple-icon.png and app/opengraph-image.png are picked
  // up automatically by the file conventions; this sets the sharing text.
  openGraph: {
    title: "Zubia: homes and land in Uganda",
    description:
      "Buy, rent or find land across Kampala, Wakiso, Entebbe and Mukono.",
    siteName: "Zubia Rentals",
    type: "website",
  },
};

// The public site's header and footer live in app/(site)/layout.tsx,
// and the admin has its own layout in app/admin.
export default function RootLayout({ children, modal }: LayoutProps<"/">) {
  return (
    <html
      lang="en"
      className={`${geist.variable} h-full antialiased`}
    >
      <body className="flex min-h-full flex-col bg-surface font-sans">
        {children}
        {/* Listing pop-up (app/@modal), shown over whatever page is open. */}
        {modal}
        <Toaster richColors position="top-center" />
      </body>
    </html>
  );
}
