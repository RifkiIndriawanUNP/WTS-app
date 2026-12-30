import { Suspense } from "react";
import { TimelineView } from "@/features/timeline";

export default function Page() {
  return (
    <Suspense>
      <TimelineView />
    </Suspense>
  );
}
