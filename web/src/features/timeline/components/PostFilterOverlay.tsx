"use client";
import { useState } from "react";
import { Overlay } from "@/shared/overlay/Overlay";
import { tags } from "../data/posts";

export type PostFilter = { tag: string; range: string; photo: boolean; hideClosed: boolean; sort: string };
export const emptyFilter: PostFilter = { tag: "Semua", range: "Kapan saja", photo: false, hideClosed: false, sort: "Terpopuler" };
export const sorts = ["Terbaru", "Terpopuler", "Teratas", "Paling banyak komentar", "Segera berakhir"];
export const ranges = ["Kapan saja", "24 jam terakhir", "Minggu ini", "Bulan ini"];

const Chips = ({ items, value, on }: { items: string[]; value: string; on: (v: string) => void }) => (
  <div className="flex flex-wrap gap-2">{items.map((o) => <button type="button" key={o} aria-pressed={value === o} onClick={() => on(o)} className={`glass-btn rounded-full px-4 py-2 text-sm font-semibold ${value === o ? "glass-on" : ""}`}>{o}</button>)}</div>
);
const Toggle = ({ label, hint, on, set }: { label: string; hint: string; on: boolean; set: (v: boolean) => void }) => (
  <label className="mt-3 flex items-center justify-between gap-3 rounded-2xl bg-white/50 px-4 py-3">
    <span className="text-sm"><b className="block">{label}</b>{hint}</span>
    <input type="checkbox" role="switch" checked={on} onChange={(e) => set(e.target.checked)} className="size-5" />
  </label>
);

export function PostFilterOverlay({ value, onApply, onClose }: { value: PostFilter; onApply: (f: PostFilter) => void; onClose: () => void }) {
  const [d, setD] = useState(value);
  const p = <K extends keyof PostFilter>(k: K) => (v: PostFilter[K]) => setD((x) => ({ ...x, [k]: v }));
  return (
    <Overlay title="Filter" wide onClose={onClose}>
      <p className="mb-2 mt-4 text-base font-bold">Kategori</p>
      <Chips items={["Semua", ...tags]} value={d.tag} on={p("tag")} />
      <div className="grid gap-x-6 md:grid-cols-2">
        <div><p className="mb-2 mt-4 text-base font-bold">Waktu</p><Chips items={ranges} value={d.range} on={p("range")} /></div>
        <div><p className="mb-2 mt-4 text-base font-bold">Urutkan</p><Chips items={sorts} value={d.sort} on={p("sort")} /></div>
      </div>
      <Toggle label="Hanya postingan berfoto" hint="Sembunyikan postingan tanpa gambar" on={d.photo} set={p("photo")} />
      <Toggle label="Sembunyikan yang sudah selesai" hint="Postingan yang ditandai Selesai" on={d.hideClosed} set={p("hideClosed")} />
      <div className="mt-5 flex justify-end gap-3 border-t border-white/70 pt-4 text-sm font-semibold">
        <button onClick={() => setD(emptyFilter)} className="glass-btn rounded-full px-6 py-3">Atur Ulang</button>
        <button onClick={() => { onApply(d); onClose(); }} className="glass-btn glass-on rounded-full px-8 py-3">Terapkan</button>
      </div>
    </Overlay>
  );
}
