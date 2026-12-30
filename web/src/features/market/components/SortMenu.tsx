"use client";
import { useState } from "react";

export function SortMenu({ value, options, onChange }: { value: string; options: string[]; onChange: (v: string) => void }) {
  const [open, setOpen] = useState(false);
  return (
    <div className="relative ml-auto" onBlur={(e) => !e.currentTarget.contains(e.relatedTarget) && setOpen(false)}>
      <button onClick={() => setOpen(!open)} aria-expanded={open} className="glass flex items-center gap-2 rounded-lg px-3 py-1.5 text-sm font-semibold">
        {value} <span aria-hidden>⌄</span>
      </button>
      {open && (
        <div className="glass-menu absolute right-0 top-full z-10 mt-1 w-40 rounded-xl p-1">
          {options.map((o) => (
            <button key={o} onClick={() => { onChange(o); setOpen(false); }}
              className={`block w-full rounded-lg px-3 py-2 text-left text-sm font-semibold ${o === value ? "bg-orange-100 text-orange-700" : "hover:bg-white"}`}>
              {o}
            </button>
          ))}
        </div>
      )}
    </div>
  );
}
