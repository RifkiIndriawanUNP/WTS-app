"use client";
import { useState } from "react";
import { useStored } from "@/core/storage/useStored";
import { products } from "../data/products";

const none: string[] = [];
const popular = ["ESP32", "Jas lab", "Kalkulator", "Buku kalkulus", "Laptop"];

// Dropdown di bawah kolom cari; halaman hasil baru dibuka setelah Enter / memilih saran
export function SearchBox({ query = "", onSubmit }: { query?: string; onSubmit: (q: string) => void }) {
  const [draft, setDraft] = useState(query);
  const [open, setOpen] = useState(false);
  const [history, saveHistory] = useStored("wts.market_search_history", none);
  const typed = draft.trim().toLowerCase();
  const suggestions = products.filter((p) => p.title.toLowerCase().includes(typed)).slice(0, 6).map((p) => p.title);

  const submit = (text: string) => {
    const q = text.trim();
    if (!q) return;
    setDraft(q);
    setOpen(false);
    (document.activeElement as HTMLElement | null)?.blur();
    saveHistory([q, ...history.filter((h) => h !== q)].slice(0, 6));
    onSubmit(q);
  };
  const row = (text: string, icon: string) => (
    <button key={icon + text} type="button" onClick={() => submit(text)} className="flex w-full gap-3 rounded-lg px-3 py-2 text-left text-sm hover:bg-slate-200/60">
      <span aria-hidden className="text-slate-400">{icon}</span>
      <span className="truncate">{text}</span>
    </button>
  );

  return (
    <form className="relative w-full max-w-[564px]" onSubmit={(e) => { e.preventDefault(); submit(draft); }}
      onBlur={(e) => !e.currentTarget.contains(e.relatedTarget) && setOpen(false)}
      onKeyDown={(e) => e.key === "Escape" && setOpen(false)}>
      <input value={draft} onFocus={() => setOpen(true)} onClick={() => setOpen(true)} onChange={(e) => { setDraft(e.target.value); setOpen(true); }}
        placeholder="Cari barang, buku, alat praktik" aria-label="Cari barang" autoComplete="off" className="w-full rounded-full bg-slate-200/70 px-4 py-2 text-base" />
      {open && (
        <div tabIndex={-1} className="glass-menu absolute inset-x-0 top-full z-30 mt-2 rounded-2xl p-2">
          {typed ? (
            <>{row(draft, "⌕")}{suggestions.map((s) => row(s, "↗"))}</>
          ) : (
            <>
              {history.length > 0 && (
                <>
                  <p className="flex justify-between px-3 py-1 text-sm font-bold">Pencarian terakhir
                    <button type="button" onClick={() => saveHistory([])} className="text-blue-600">Hapus semua</button>
                  </p>
                  {history.map((h) => (
                    <div key={h} className="flex items-center">
                      {row(h, "◷")}
                      <button type="button" aria-label={`Hapus ${h}`} onClick={() => saveHistory(history.filter((x) => x !== h))} className="px-3 text-slate-400">✕</button>
                    </div>
                  ))}
                </>
              )}
              <p className="px-3 py-1 text-sm font-bold">Pencarian populer</p>
              {popular.map((s) => row(s, "↗"))}
            </>
          )}
        </div>
      )}
    </form>
  );
}
