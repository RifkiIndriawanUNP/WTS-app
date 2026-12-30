"use client";
import { useState } from "react";
import { Overlay } from "@/shared/overlay/Overlay";
import { categories, products } from "../data/products";

const groups: Record<string, string[]> = {
  Kategori: categories.slice(1),
  Jenis: ["Dijual", "Sewa"],
  Kondisi: ["Baru", "Second"],
  "Titik COD": [...new Set(products.map((p) => p.pickup))],
  Penawaran: ["Bisa nego"],
};
type Props = { value: Record<string, string>; onApply: (v: Record<string, string>) => void; onClose: () => void };

export function FilterOverlay({ value, onApply, onClose }: Props) {
  const [draft, setDraft] = useState(value);
  return (
    <Overlay title="Filter" onClose={onClose} wide>
        <div className="grid gap-x-6 md:grid-cols-2">
        {Object.entries(groups).map(([name, options]) => (
          <fieldset key={name} className={`mt-4 ${name === "Kategori" || name === "Titik COD" ? "md:col-span-2" : ""}`}>
            <legend className="mb-2 text-sm font-bold">{name}</legend>
            <div className="flex flex-wrap gap-2">
              {options.map((o) => (
                <button key={o} aria-pressed={draft[name] === o} onClick={() => setDraft({ ...draft, [name]: draft[name] === o ? "" : o })}
                  className={`glass-btn rounded-full px-4 py-2 text-sm font-semibold ${draft[name] === o ? "glass-on" : ""}`}>
                  {o}
                </button>
              ))}
            </div>
          </fieldset>
        ))}
        </div>
        <div className="mt-6 flex justify-end gap-3 text-sm font-semibold">
          <button onClick={() => setDraft({})} className="glass-btn rounded-full px-6">Reset</button>
          <button onClick={() => { onApply(draft); onClose(); }} className="glass-btn glass-on rounded-full px-7 py-2.5">Terapkan</button>
        </div>
    </Overlay>
  );
}
