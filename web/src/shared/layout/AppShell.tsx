"use client";
import "./glass.css";
import { Plus_Jakarta_Sans } from "next/font/google";
import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import { useEffect, useRef, useState, type ReactNode } from "react";
import { NotifPanel } from "@/features/notifications/components/NotifPanel";
import { useNotifs } from "@/features/notifications/data/useNotifs";
import { TransactionPanel } from "@/features/transactions/components/TransactionPanel";

const font = Plus_Jakarta_Sans({ subsets: ["latin"] });
const icons = {
  Home: "M3 11l9-8 9 8M5 10v10h14V10",
  Market: "M4 9l2-5h12l2 5M4 9h16M5 9v11h14V9M9 20v-6h6v6",
  Chat: "M21 11.5a8.5 8.5 0 01-12.5 7.5L3 21l2-5.5A8.5 8.5 0 1121 11.5z",
  Notifikasi: "M6 16V11a6 6 0 1112 0v5l2 2H4zM10 21h4",
  Buat: "M12 4v16M4 12h16",
  Transaksi: "M4 7h16v13H4zM4 7l2-3h12l2 3M9 11a3 3 0 006 0",
  Saved: "M6 3h12v18l-6-4-6 4z",
  Profile: "M12 12a4 4 0 100-8 4 4 0 000 8zM4 21a8 8 0 0116 0",
  Lainnya: "M5 12h.01M12 12h.01M19 12h.01",
  Filter: "M4 5h16l-6 7v6l-4 2v-8z",
};
const Icon = ({ name }: { name: keyof typeof icons }) => (
  <svg viewBox="0 0 24 24" className="size-5" fill="none" stroke="currentColor" strokeWidth={name === "Lainnya" ? 3 : 1.7} strokeLinecap="round" strokeLinejoin="round" aria-hidden>
    <path d={icons[name]} />
  </svg>
);
const links: Record<string, string> = { Home: "/", Market: "/market", Chat: "/chat", Saved: "/saved", Profile: "/me" };
// halaman lain yang menyalakan ikon yang sama (mis. /post/.. dan /search untuk Home)
const owns: Record<string, string[]> = { Home: ["/post", "/search"], Profile: ["/u/"] };
const menus: Record<string, string[]> = { Buat: ["Want to Share", "Want to Sell"], Lainnya: ["Pengaturan", "Tema", "Logout"] };
const rail = ["Home", "Market", "Chat", "Notifikasi", "Buat", "Transaksi", "Saved", "Profile", "Lainnya"] as const;

let lastLeft: number | null = null; // posisi navbar sebelumnya (px), untuk animasi geser

type Props = { full?: boolean; children: ReactNode; title?: string; search?: string; onSearch?: (v: string) => void; onFilter?: () => void; filterActive?: boolean; searchBox?: ReactNode; fab?: "share" | "sell" };

export function AppShell({ children, title = "Wts.", search, onSearch, onFilter, filterActive, fab, searchBox, full = false }: Props) {
  const nav = useRef<HTMLElement>(null);
  // geser navbar saat masuk/keluar halaman layar penuh (chat)
  const [panel, setPanel] = useState("");
  const { unread } = useNotifs();
  const left = full ? 8 : panel ? 10 : 44;
  useEffect(() => {
    const from = lastLeft;
    lastLeft = left;
    const still = !window.matchMedia("(min-width: 768px)").matches || window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    if (from === null || from === left || still) return;
    nav.current?.animate([{ left: `${from}px` }, { left: `${left}px` }], { duration: 400, easing: "cubic-bezier(0.2, 0.8, 0.2, 1)" });
  }, [left]);
  useEffect(() => {
    if (!panel) return;
    const onKey = (e: KeyboardEvent) => e.key === "Escape" && setPanel("");
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [panel]);
  const path = usePathname();
  const router = useRouter();
  const [menu, setMenu] = useState("");
  const [notice, setNotice] = useState("");
  const say = (t: string) => { setNotice(t); setTimeout(() => setNotice(""), 2500); };
  const soon = (name: string) => {
    setMenu("");
    if (name === "Want to Sell") return router.push("/market?buat=1");
    if (name === "Want to Share") return router.push("/?buat=1");
    setNotice(`Fitur ${name} belum tersedia.`);
    setTimeout(() => setNotice(""), 2500);
  };

  return (
    <div className={`${font.className} app-bg min-h-screen text-slate-900 ${title === "Want to Sell" ? "theme-sell" : ""}`}>
      {!full && <header className="glass-bar sticky top-0 z-20 flex h-13 items-center justify-center gap-4 px-4">
        <p className="flex w-36 items-center gap-2 whitespace-nowrap font-bold">
          <span className="grid size-8 place-items-center rounded-xl bg-blue-700 text-sm text-white">W</span>
          {title}
        </p>
        {searchBox ?? <input type="search" value={search ?? ""} onChange={(e) => onSearch?.(e.target.value)} onFocus={() => !onSearch && soon("Pencarian")}
          placeholder="Search" aria-label="Cari" className="w-full max-w-[564px] rounded-full bg-slate-200/70 px-4 py-2 text-base" />}
        <button onClick={onFilter ?? (() => soon("Filter"))} aria-label="Filter" className={`grid size-9 shrink-0 place-items-center rounded-full ${filterActive ? "bg-[var(--accent)] text-white" : "bg-slate-200/70 text-slate-600"}`}>
          <Icon name="Filter" />
        </button>
      </header>}

      <nav ref={nav} aria-label="Navigasi utama" className={`glass-bar fixed inset-x-2 bottom-2 z-30 flex justify-around rounded-full p-1 md:inset-x-auto md:bottom-auto ${left === 8 ? "md:left-2" : left === 10 ? "md:left-[10px]" : "md:left-11"} md:top-1/2 md:w-16 md:-translate-y-1/2 md:flex-col md:items-center md:gap-0.5 md:py-4`}>
        {rail.map((name) => {
          const href = links[name];
          const active = !href ? panel === name : href === "/" ? path === "/" || owns.Home.some((p) => path.startsWith(p)) : !!href && (path.startsWith(href) || !!owns[name]?.some((p) => path.startsWith(p)));
          const isPanel = name === "Notifikasi" || name === "Transaksi"; // panel: ikon saja yang biru, tanpa bulatan
          const cls = `relative grid place-items-center rounded-full ${active && isPanel ? "size-10 text-blue-600 md:size-12" : active ? "size-14 bg-blue-100 text-blue-700" : "size-10 md:size-12 text-slate-500 hover:bg-white"} ${name === "Profile" ? "md:mt-10" : ""}`;
          const body = (
            <>
              <Icon name={name} />
              {active && !isPanel && <span className="text-[11px] font-semibold">{name}</span>}
              {name === "Notifikasi" && unread > 0 && <span className="absolute right-3 top-2 size-1.5 rounded-full bg-red-500" />}
            </>
          );
          return href ? (
            <Link key={name} href={href} title={name} aria-label={name} className={cls}>{body}</Link>
          ) : (
            <div key={name} className="relative">
              <button title={name} aria-label={name} className={cls} onClick={() => (menus[name] ? setMenu(menu === name ? "" : name) : name === "Notifikasi" || name === "Transaksi" ? (setMenu(""), setPanel(panel === name ? "" : name)) : soon(name))}>{body}</button>
              {menu === name && (
                <div className="glass-menu absolute bottom-full right-0 w-44 rounded-2xl p-2 md:bottom-0 md:left-full md:right-auto md:ml-4">
                  {menus[name].map((item) => (
                    <button key={item} onClick={() => soon(item)} className="block w-full rounded-xl px-3 py-2 text-left text-sm font-medium hover:bg-white">{item}</button>
                  ))}
                </div>
              )}
            </div>
          );
        })}
      </nav>

      {panel && <div className="fixed inset-0 z-20" onClick={() => setPanel("")} aria-hidden />}
      {panel === "Notifikasi" && <NotifPanel onClose={() => setPanel("")} notify={say} />}
      {panel === "Transaksi" && <TransactionPanel onClose={() => setPanel("")} />}

      <main className={full ? "pb-[4.5rem] md:pb-0 md:pl-[5.5rem]" : "pb-20 md:px-28"}>{children}</main>

      {fab && (
        <button onClick={() => soon(fab === "share" ? "Want to Share" : "Want to Sell")} aria-label={fab === "share" ? "Buat postingan" : "Buat barang"} className={`fixed bottom-20 right-6 z-20 grid size-14 place-items-center rounded-full text-white shadow-lg md:bottom-7 ${fab === "share" ? "bg-blue-600" : "bg-orange-700"}`}>
          <Icon name="Buat" />
        </button>
      )}
      {notice && <p role="status" className="glass fixed bottom-24 left-1/2 z-[60] -translate-x-1/2 rounded-full px-5 py-2.5 text-sm font-semibold">{notice}</p>}
    </div>
  );
}
