import type { Metadata } from "next";
import Link from "next/link";
import { FileSearch } from "lucide-react";
import { PageHeader } from "@/components/admin/PageHeader";
import { TitleCheckActions } from "@/components/admin/TitleCheckActions";
import { Badge } from "@/components/ui/badge";
import { Card, CardContent } from "@/components/ui/card";
import { getTitleCheckOrders } from "@/lib/data/admin";
import { formatPhone } from "@/lib/format";

export const metadata: Metadata = { title: "Title checks" };

const TENURE_LABELS: Record<string, string> = {
  mailo: "Mailo",
  freehold: "Freehold",
  leasehold: "Leasehold",
  kibanja: "Kibanja",
  condominium: "Condominium",
};

/*
  Work queue for title checks somebody has paid for.

  This exists because paying does not set the badge. The badge means
  Zubia searched the title at the land registry, so an order has to
  wait for a person to do that — and before this page, those orders
  sat in the payments table where nobody would think to look.

  Outstanding first. A paid order nobody has actioned is the only thing
  on this page that is costing anything.
*/
export default async function TitleChecksPage() {
  const orders = await getTitleCheckOrders();
  const open = orders.filter((o) => !o.done && o.status === "succeeded");
  const closed = orders.filter((o) => o.done || o.status === "refunded");

  return (
    <>
      <PageHeader
        title="Title checks"
        description={
          open.length === 0
            ? "Nothing waiting"
            : `${open.length} paid and waiting for a search`
        }
      />

      {orders.length === 0 ? (
        <Card>
          <CardContent className="py-12 text-center">
            <FileSearch className="mx-auto size-8 text-subtle" />
            <p className="mt-3 font-display font-bold text-ink">
              No title checks ordered yet
            </p>
            <p className="mx-auto mt-1 max-w-sm text-sm text-subtle">
              Agents order these from their own listings. Paying buys the
              search, not the badge — the badge goes on here, once somebody
              has actually searched the registry.
            </p>
          </CardContent>
        </Card>
      ) : (
        <div className="space-y-6">
          {open.length > 0 && (
            <section className="space-y-3">
              {open.map((o) => (
                <Card key={o.paymentId}>
                  <CardContent className="flex flex-wrap items-start justify-between gap-4 py-4">
                    <div className="min-w-0">
                      <div className="flex flex-wrap items-center gap-2">
                        <Badge className="bg-warning-tint text-ink">
                          Waiting
                        </Badge>
                        <Badge variant="outline">
                          {o.tenure ? (TENURE_LABELS[o.tenure] ?? o.tenure) : "–"}
                        </Badge>
                        <span className="text-xs text-subtle">
                          UGX {o.amountUgx.toLocaleString("en-UG")} paid
                          {o.paidAt &&
                            ` · ${o.paidAt.toLocaleDateString("en-GB", { day: "numeric", month: "short" })}`}
                        </span>
                      </div>
                      <p className="mt-1.5 font-display font-bold text-ink">
                        <Link
                          href={`/admin/listings/${o.listingId}`}
                          className="hover:underline"
                        >
                          {o.listingTitle}
                        </Link>
                      </p>
                      <p className="text-sm text-subtle">
                        {o.area}, {o.district}
                        {o.buyerName && ` · ordered by ${o.buyerName}`}
                        {o.buyerPhone && ` · ${formatPhone(o.buyerPhone)}`}
                      </p>
                    </div>
                    <TitleCheckActions
                      listingId={o.listingId}
                      paymentId={o.paymentId}
                    />
                  </CardContent>
                </Card>
              ))}
            </section>
          )}

          {closed.length > 0 && (
            <section>
              <h2 className="mb-3 font-display text-sm font-bold text-subtle">
                Done
              </h2>
              <div className="space-y-2">
                {closed.map((o) => (
                  <Card key={o.paymentId}>
                    <CardContent className="flex flex-wrap items-center justify-between gap-3 py-3">
                      <div className="min-w-0">
                        <p className="truncate text-sm font-semibold text-ink">
                          {o.listingTitle}
                        </p>
                        <p className="text-xs text-subtle">
                          {o.area}, {o.district}
                        </p>
                      </div>
                      <Badge
                        className={
                          o.status === "refunded"
                            ? "bg-destructive/10 text-destructive"
                            : "bg-primary-tint text-primary"
                        }
                      >
                        {o.status === "refunded" ? "Refunded" : "Badge on"}
                      </Badge>
                    </CardContent>
                  </Card>
                ))}
              </div>
            </section>
          )}
        </div>
      )}
    </>
  );
}
