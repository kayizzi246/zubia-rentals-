"use client";

import { Check, X } from "lucide-react";
import { useTransition } from "react";
import { toast } from "sonner";
import { setReviewStatus } from "@/app/admin/actions";
import { Button } from "@/components/ui/button";
import type { ReviewStatus } from "@/lib/db/enums";

export function ReviewActions({ id, status }: { id: string; status: ReviewStatus }) {
  const [pending, start] = useTransition();
  const run = (next: "approved" | "rejected") =>
    start(async () => {
      const r = await setReviewStatus(id, next);
      if (r.ok) toast.success(r.message);
      else toast.error(r.message);
    });

  return (
    <div className="flex gap-2">
      {status !== "approved" && (
        <Button size="sm" className="h-9" disabled={pending} onClick={() => run("approved")}>
          <Check /> Approve
        </Button>
      )}
      {status !== "rejected" && (
        <Button size="sm" variant="outline" className="h-9" disabled={pending} onClick={() => run("rejected")}>
          <X /> {status === "approved" ? "Take down" : "Reject"}
        </Button>
      )}
    </div>
  );
}
