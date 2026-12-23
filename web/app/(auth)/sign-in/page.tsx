import type { Metadata } from "next";
import { AuthAside } from "@/components/account/AuthAside";
import { AuthForms } from "@/components/AuthForms";
import { SplitShell } from "@/components/shell/SplitShell";
import { isGoogleConfigured, isSmsConfigured } from "@/lib/auth/providers";

export const metadata: Metadata = { title: "Sign in | Zubia" };

export default function SignInPage() {
  /*
    Read on the server, so the page knows which methods are real before
    it renders one. Adding credentials and restarting switches a method
    on — no code change here.
  */
  const googleEnabled = isGoogleConfigured();
  const smsEnabled = isSmsConfigured();

  return (
    <SplitShell aside={<AuthAside />}>
      <AuthForms googleEnabled={googleEnabled} smsEnabled={smsEnabled} />
    </SplitShell>
  );
}
