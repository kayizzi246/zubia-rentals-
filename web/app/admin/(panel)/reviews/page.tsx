import type { Metadata } from "next";
import { PageHeader } from "@/components/admin/PageHeader";
import { ReviewActions } from "@/components/admin/ReviewActions";
import { Stars } from "@/components/agents/Stars";
import { Badge } from "@/components/ui/badge";
import { Card, CardContent } from "@/components/ui/card";
import { getAdminReviews } from "@/lib/data/reviews";
import { shownEmail } from "@/lib/format";

export const metadata: Metadata = { title: "Reviews" };

const STATUS = { pending: "Waiting", approved: "Live", rejected: "Rejected" } as const;

export default async function ReviewsPage() {
  const reviews = await getAdminReviews();
  const waiting = reviews.filter((r) => r.status === "pending").length;

  return (
    <>
      <PageHeader title="Agent reviews" description={waiting ? `${waiting} waiting to be read` : "Nothing waiting"} />
      {reviews.length === 0 ? (
        <Card>
          <CardContent className="py-12 text-center text-muted-foreground">No reviews yet.</CardContent>
        </Card>
      ) : (
        <div className="space-y-3">
          {reviews.map((r) => (
            <Card key={r.id} className={r.status === "rejected" ? "opacity-60" : ""}>
              <CardContent className="space-y-3">
                <div className="flex flex-wrap items-start justify-between gap-3">
                  <div>
                    <div className="flex flex-wrap items-center gap-2">
                      <p className="font-semibold capitalize">{r.agentKey}</p>
                      <Stars rating={r.rating} />
                      <Badge variant={r.status === "pending" ? "secondary" : "outline"}>{STATUS[r.status]}</Badge>
                    </div>
                    <p className="text-xs text-muted-foreground">
                      {r.name ? `${r.name} · ` : ""}
                      {shownEmail(r.email) ?? "Phone only"} ·{" "}
                      {r.createdAt.toLocaleDateString("en-GB", { day: "numeric", month: "short", year: "numeric" })}
                    </p>
                  </div>
                  <ReviewActions id={r.id} status={r.status} />
                </div>
                <p className="whitespace-pre-line break-words">{r.body}</p>
              </CardContent>
            </Card>
          ))}
        </div>
      )}
    </>
  );
}
