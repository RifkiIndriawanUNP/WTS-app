"use client";
import { Overlay } from "@/shared/overlay/Overlay";
import { categories } from "../data/products";

export function ShortcutOverlay({ value, onChange, onClose }: { value: string[]; onChange: (v: string[]) => void; onClose: () => void }) {
  return (
    <Overlay title="Edit pintasan" onClose={onClose}>
      <p className="mt-2 text-sm text-slate-500">Pilih kategori yang tampil di baris tab. Minimal 3.</p>
      <div className="mt-4 flex flex-wrap gap-2">
        {categories.slice(1).map((c) => {
          const on = value.includes(c);
          return (
            <button key={c} aria-pressed={on} disabled={on && value.length <= 3}
              onClick={() => onChange(on ? value.filter((x) => x !== c) : [...value, c])}
              className={`glass-btn rounded-full px-4 py-2 text-sm font-semibold disabled:opacity-60 ${on ? "glass-on" : ""}`}>
              {on ? "✓ " : "+ "}{c}
            </button>
          );
        })}
      </div>
    </Overlay>
  );
}
