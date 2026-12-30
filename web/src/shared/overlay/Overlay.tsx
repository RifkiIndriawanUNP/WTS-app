import type { ReactNode } from "react";

type Props = { title: string; onClose: () => void; children: ReactNode; wide?: boolean; badge?: string; subtitle?: string; aside?: ReactNode };

export function Overlay({ title, onClose, children, wide, badge, subtitle, aside }: Props) {
  return (
    <div className="glass-backdrop fixed inset-0 z-50 grid place-items-center p-4" onClick={onClose}>
      <div role="dialog" aria-modal="true" aria-label={title} onClick={(e) => e.stopPropagation()} onKeyDown={(e) => e.key === "Escape" && onClose()}
        className={`glass-panel max-h-[96vh] w-full overflow-y-auto rounded-3xl p-7 ${wide ? "max-w-[960px]" : "max-w-[550px]"}`}>
        <div className="flex flex-wrap items-start gap-3 border-b border-white/70 pb-4">
          <div className="mr-auto">
            <div className="flex items-center gap-3">
              <h2 className="text-[28px] font-bold leading-9">{title}</h2>
              {badge && <span className="glass-btn rounded-full px-3 py-1 text-xs font-bold">{badge}</span>}
            </div>
            {subtitle && <p className="text-sm">{subtitle}</p>}
          </div>
          {aside}
          <button autoFocus onClick={onClose} aria-label="Tutup" className="glass-btn size-11 rounded-full">✕</button>
        </div>
        {children}
      </div>
    </div>
  );
}
