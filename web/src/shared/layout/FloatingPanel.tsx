import type { ReactNode } from "react";

// Panel kaca yang melayang di samping navbar (Notifikasi, Transaksi)
export function FloatingPanel({ title, onClose, children }: { title: string; onClose: () => void; children: ReactNode }) {
  return (
    <div role="dialog" aria-label={title}
      className="glass-panel fixed inset-x-2 bottom-24 top-16 z-30 flex flex-col rounded-3xl p-4 md:inset-x-auto md:bottom-auto md:left-[92px] md:top-[108px] md:h-[min(580px,calc(100dvh-128px))] md:w-[330px]">
      <div className="flex items-center justify-between">
        <h2 className="text-[22px] font-bold leading-7">{title}</h2>
        <button onClick={onClose} aria-label="Tutup panel" className="glass-btn size-8 rounded-full text-sm md:hidden">✕</button>
      </div>
      {children}
    </div>
  );
}
