import { Suspense } from "react";
import { SearchView } from "@/features/market";

export default function Page() {
  return (
    <Suspense>
      <SearchView />
    </Suspense>
  );
}
