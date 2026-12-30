"use client";
import { useLocal } from "@/core/storage/useLocal";
import { notifications, seedRead } from "./notifications";

const none: string[] = [];

export function useNotifs() {
  const [read, setRead] = useLocal<string[]>("wts.notif_read", seedRead);
  const [done, setDone] = useLocal<string[]>("wts.notif_done", none);
  return {
    items: notifications, read, done,
    unread: notifications.filter((n) => !read.includes(n.id)).length,
    markRead: (id: string) => setRead((r) => (r.includes(id) ? r : [...r, id])),
    markAll: () => setRead(notifications.map((n) => n.id)),
    resolve: (id: string) => { setDone((d) => [...d, id]); setRead((r) => (r.includes(id) ? r : [...r, id])); },
  };
}
