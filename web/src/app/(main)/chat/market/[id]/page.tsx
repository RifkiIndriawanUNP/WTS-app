import { Suspense } from "react";
import { ChatView } from "@/features/chat/market";

export default function Page() {
  return (
    <Suspense>
      <ChatView />
    </Suspense>
  );
}
