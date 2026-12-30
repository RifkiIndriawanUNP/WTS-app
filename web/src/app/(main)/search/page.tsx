import { Suspense } from "react";
import { SearchPage } from "@/features/search";

export default function Page() {
  return (
    <Suspense>
      <SearchPage />
    </Suspense>
  );
}
