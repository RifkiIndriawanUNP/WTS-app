import { Suspense } from "react";
import { SavedView } from "@/features/saved";

export default function Page() {
  return (
    <Suspense>
      <SavedView />
    </Suspense>
  );
}
