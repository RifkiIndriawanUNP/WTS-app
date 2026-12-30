"use client";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { approve, depart } from "@/features/chat/market/data/store";
import { FloatingPanel } from "@/shared/layout/FloatingPanel";
import { timeAgo } from "@/features/timeline/domain/post";
import { notifications, type NotifAction, type NotifType } from "../data/notifications";
import { useNotifs } from "../data/useNotifs";

const icons: Record<NotifType, [string, string]> = {
  offer: ["M4 7h16l-1.5 9h-13zM9 7V5a3 3 0 016 0v2", "bg-blue-100 text-blue-600"],
  reminder: ["M12 7v5l3 2M12 21a9 9 0 100-18 9 9 0 000 18z", "bg-orange-100 text-orange-600"],
  comment: ["M21 11.5a8.5 8.5 0 01-12.5 7.5L3 21l2-5.5A8.5 8.5 0 1121 11.5z", "bg-purple-100 text-purple-600"],
  upvote: ["M12 20V5M5 12l7-7 7 7", "bg-pink-100 text-pink-600"],
  system: ["M12 8h.01M11 12h1v5h1M12 21a9 9 0 100-18 9 9 0 000 18z", "bg-slate-200 text-slate-600"],
  status: ["M5 13l4 4L19 7", "bg-emerald-100 text-emerald-600"],
  mention: ["M16 12a4 4 0 11-8 0 4 4 0 018 0zm0 0v1.5a2.5 2.5 0 005 0V12a9 9 0 10-3.5 7", "bg-purple-100 text-purple-600"],
  message: ["M21 11.5a8.5 8.5 0 01-12.5 7.5L3 21l2-5.5A8.5 8.5 0 1121 11.5z", "bg-blue-100 text-blue-600"],
};
const groupOf = (m: number) => (m < 1440 ? "Hari ini" : m < 2880 ? "Kemarin" : m < 10080 ? "Minggu ini" : "Lebih lama");
const label: Record<NotifAction, string> = { approve: "Setujui", view: "Lihat", depart: "Berangkat" };

export function NotifPanel({ onClose, notify }: { onClose: () => void; notify: (t: string) => void }) {
  const router = useRouter();
  const { read, done, unread, markRead, markAll, resolve } = useNotifs();
  const [tab, setTab] = useState("Semua");
  const shown = notifications.filter((n) => tab === "Semua" || (tab === "Market" ? n.category === "market" : n.category !== "market"));
  const groups = ["Hari ini", "Kemarin", "Minggu ini", "Lebih lama"].map((g) => [g, shown.filter((n) => groupOf(n.ageMin) === g)] as const).filter(([, l]) => l.length);

  const open = (id: string, route?: string) => { markRead(id); if (route) { onClose(); router.push(route); } };
  const act = (id: string, a: NotifAction, room?: string, route?: string) => {
    if (a === "view") return open(id, route);
    if (a === "approve" && room) { approve(room); notify("Kesepakatan disetujui."); }
    if (a === "depart" && room) { depart(room); notify("Status: kamu sedang berangkat."); }
    resolve(id);
  };

  return (
    <FloatingPanel title="Notifikasi" onClose={onClose}>
      <div className="glass-btn mt-3 grid grid-cols-3 gap-1 rounded-full p-1">
        {["Semua", "Pribadi", "Market"].map((t) => <button key={t} onClick={() => setTab(t)} aria-pressed={tab === t} className={`rounded-full py-1.5 text-sm font-semibold ${tab === t ? "bg-[var(--accent)] text-white" : ""}`}>{t}</button>)}
      </div>
      {unread > 0 && <button onClick={markAll} className="mt-2 self-start text-xs font-semibold text-blue-600">Tandai semua dibaca</button>}
      <div className="mt-1 min-h-0 flex-1 overflow-y-auto pr-1">
        {groups.length === 0 && <p className="py-10 text-center text-sm text-slate-600">Belum ada notifikasi. Tawaran, pengingat jadwal COD, dan balasan di postinganmu akan muncul di sini.</p>}
        {groups.map(([g, list]) => (
          <section key={g}>
            <p className="mt-3 text-xs font-semibold text-slate-600">{g}</p>
            {list.map((n) => {
              const [path, color] = icons[n.type];
              const unreadNow = !read.includes(n.id);
              const acts = done.includes(n.id) ? [] : n.actions;
              return (
                <div key={n.id} className="flex gap-3 border-b border-white/60 py-3 last:border-0">
                  <span className={`grid size-9 shrink-0 place-items-center rounded-xl ${color}`}>
                    <svg viewBox="0 0 24 24" className="size-5" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" aria-hidden><path d={path} /></svg>
                  </span>
                  <div className="min-w-0 flex-1">
                    <button onClick={() => open(n.id, n.route)} className="block w-full text-left">
                      <span className="flex items-start justify-between gap-2"><b className="text-[13px] leading-5">{n.title}</b>{unreadNow && <span aria-label="Belum dibaca" className="mt-1.5 size-2 shrink-0 rounded-full bg-blue-600" />}</span>
                      {n.tag && acts.length > 0 && <span className="rounded-full bg-amber-100 px-2 py-0.5 text-[11px] font-semibold text-amber-700">{n.tag}</span>}
                      <span className="mt-0.5 block text-xs leading-4 text-slate-600">{n.body}</span>
                      <span className="text-[11px] text-slate-500">{n.ageMin < 60 ? `${n.ageMin} menit lalu` : timeAgo(n.ageMin)}</span>
                    </button>
                    {acts.length > 0 && (
                      <div className="mt-2 flex gap-2">
                        {acts.map((a) => <button key={a} onClick={() => act(n.id, a, n.room, n.route)} className={`rounded-full px-3.5 py-1 text-xs font-semibold ${a === "view" ? "glass-btn" : "bg-blue-600 text-white"}`}>{label[a]}</button>)}
                      </div>
                    )}
                  </div>
                </div>
              );
            })}
          </section>
        ))}
      </div>
    </FloatingPanel>
  );
}
