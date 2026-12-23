/*
  No header, no footer.

  The pages in this group are single tasks: sign in, or add a listing.
  Both use the split shell, which carries its own logo and its own
  footer links — the site chrome on top of that meant two Zubia marks
  on one screen and a nav inviting you away from the thing you came to
  finish.

  The group changes no URLs. /sign-in and /account/listings/new are
  exactly where they were; only the layout wrapping them differs.
*/
export default function FocusLayout({ children }: LayoutProps<"/">) {
  return children;
}
