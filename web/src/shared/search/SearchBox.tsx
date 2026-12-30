"use client";
import { useState } from "react";
import { useStored } from "@/core/storage/useStored";

const none: string[] = [];
type Props = {
  storageKey: string; placeholder: string; query?: string; suggest: (q: string) => string[];
  popular?: string[]; chips?: { title: string; items: string[]; onPick: (v: string) => void };
  onSubmit: (q: string) => void;
};

// Seperti YouTube: dropdown di bawah kolom cari, halaman hasil baru dibuka setelah Enter / pilih saran
export function SearchBox({ storageKey, placeholder, query = "", suggest, popular = [], chips, onSubmit }: Props) {
  const [draft, setDraft] = useState(query);
  const [open, setOpen] = useState(false);
  const [history, saveHistory] = useStored(storageKey, none);
  const typed = draft.trim().toLowerCase();

  const submit = (text: string) => {
    const q = text.trim();
    if (q.length < 2) return;
    setDraft(q);
    setOpen(false);
    (document.activeElement as HTMLElement | null)?.blur();
    saveHistory([q, ...history.filter((h) => h !== q)].slice(0, 6));
    onSubmit(q);
  };
  const row = (text: string, icon: string) => (
    <button key={icon + text} type="button" onClick={() => submit(text)} className="flex w-full gap-3 rounded-lg px-3 py-2 text-left text-sm hover:bg-slate-200/60">
      <span aria-hidden className="text-slate-400">{icon}</span><span className="truncate">{text}</span>
    </button>
  );

  return (
    <form className="relative w-full max-w-[564px]" onSubmit={(e) => { e.preventDefault(); submit(draft); }}
      onBlur={(e) => !e.currentTarget.contains(e.relatedTarget) && setOpen(false)} onKeyDown={(e) => e.key === "Escape" && setOpen(false)}>
      <input value={draft} onFocus={() => setOpen(true)} onClick={() => setOpen(true)} onChange={(e) => { setDraft(e.target.value); setOpen(true); }}
        placeholder={placeholder} aria-label={placeholder} autoComplete="off" className="w-full rounded-full bg-slate-200/70 px-4 py-2 text-base" />
      {open && (
        <div tabIndex={-1} className="glass-menu absolute inset-x-0 top-full z-30 mt-2 max-h-[70vh] overflow-y-auto rounded-2xl p-2">
          {typed ? (
            typed.length < 2 ? <p className="p-3 text-sm text-slate-500">Ketik minimal 2 huruf</p> : <>{row(draft, "⌕")}{suggest(typed).map((s) => row(s, "↗"))}</>
          ) : (
            <>
              {history.length > 0 && (
                <>
                  <p className="flex justify-between px-3 py-1 text-xs font-bold">Pencarian terakhir
                    <button type="button" onClick={() => saveHistory([])} className="text-blue-600">Hapus semua</button>
                  </p>
                  {history.map((h) => (
                    <div key={h} className="flex items-center">{row(h, "◷")}
                      <button type="button" aria-label={`Hapus ${h}`} onClick={() => saveHistory(history.filter((x) => x !== h))} className="px-3 text-slate-400">✕</button>
                    </div>
                  ))}
                </>
              )}
              {chips && (
                <>
                  <p className="px-3 py-1 text-xs font-bold">{chips.title}</p>
                  <div className="flex flex-wrap gap-2 px-3 pb-2">
                    {chips.items.map((c) => <button key={c} type="button" onClick={() => { setOpen(false); chips.onPick(c); }} className="glass-btn rounded-full px-3 py-1.5 text-xs font-semibold">{c}</button>)}
                  </div>
                </>
              )}
              {popular.length > 0 && <p className="px-3 py-1 text-xs font-bold">Pencarian populer</p>}
              {popular.map((s) => row(s, "↗"))}
              {history.length === 0 && !chips && popular.length === 0 && <p className="p-3 text-sm text-slate-500">Ketik untuk mencari.</p>}
            </>
          )}
        </div>
      )}
    </form>
  );
}
