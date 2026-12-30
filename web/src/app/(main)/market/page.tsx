import { Suspense } from "react";
import { MarketView } from "@/features/market";

export default function Page() {
  return (
    <Suspense>
      <MarketView />
    </Suspense>
  );
}
