import type { Metadata } from "next";
import { redirect } from "next/navigation";
import { NewListingWizard } from "@/components/account/NewListingWizard";
import { canAgent } from "@/lib/auth/agent";
import { getSessionUser } from "@/lib/auth/session";

export const metadata: Metadata = { title: "Add a listing | Zubia" };
export const instant = false;

export default async function NewListingPage() {
  const user = await getSessionUser();
  if (!user) redirect("/sign-in");
  // The action checks this again. This only stops the page rendering a
  // wizard that could never succeed at the end of it.
  if (!canAgent(user.role, "listings.own.manage")) redirect("/account/listings");

  return <NewListingWizard />;
}
