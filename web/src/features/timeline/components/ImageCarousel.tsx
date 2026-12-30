"use client";
import { useState } from "react";

export function ImageCarousel({ images, className = "aspect-[4/3]" }: { images: string[]; className?: string }) {
  const [i, setI] = useState(0);
  const [zoom, setZoom] = useState(false);
  const [failed, setFailed] = useState<number[]>([]);
  if (images.length === 0) return null;
  const arrow = "lg-clear absolute top-1/2 grid size-8 -translate-y-1/2 place-items-center rounded-full";
  const chev = (d: string) => <svg viewBox="0 0 24 24" className="size-4" fill="none" stroke="currentColor" strokeWidth="2.4" strokeLinecap="round" strokeLinejoin="round" aria-hidden><path d={d} /></svg>;
  return (
    <div className={`relative overflow-hidden rounded-xl bg-gradient-to-br from-blue-200 to-purple-200 ${className}`}>
      {/* deretan gambar yang bergeser halus saat pindah halaman */}
      <div className="flex size-full transition-transform duration-300 ease-out" style={{ transform: `translateX(-${i * 100}%)` }}>
        {images.map((src, n) => (
          <div key={n} className="size-full shrink-0" aria-hidden={n !== i}>
            {failed.includes(n) ? (
              <span className="grid size-full place-items-center"><span className="lg-ctl grid size-14 place-items-center rounded-full text-blue-600"><svg viewBox="0 0 24 24" className="size-6" fill="none" stroke="currentColor" strokeWidth="1.8" aria-hidden><rect x="4" y="5" width="16" height="14" rx="3" /><circle cx="9" cy="10" r="1.5" /><path d="M5 17l5-5 4 4 2-2 3 3" /></svg></span></span>
            ) : (
              <button onClick={() => setZoom(true)} tabIndex={n === i ? 0 : -1} aria-label="Perbesar gambar" className="block size-full">
                <img src={src} alt={`Gambar ${n + 1}`} loading="lazy" onError={() => setFailed((f) => [...f, n])} className="size-full object-cover" />
              </button>
            )}
          </div>
        ))}
      </div>
      {i > 0 && <button onClick={() => setI(i - 1)} aria-label="Gambar sebelumnya" className={`${arrow} left-2.5`}>{chev("M15 5l-7 7 7 7")}</button>}
      {i < images.length - 1 && <button onClick={() => setI(i + 1)} aria-label="Gambar berikutnya" className={`${arrow} right-2.5`}>{chev("M9 5l7 7-7 7")}</button>}
      {images.length > 1 && (
        <div className="lg-clear absolute bottom-2.5 left-1/2 flex -translate-x-1/2 gap-1 rounded-full px-1.5 py-1">
          {images.map((_, n) => <span key={n} className={`h-1 rounded-full transition-all duration-300 ${n === i ? "w-4 bg-white" : "w-1 bg-white/60"}`} />)}
        </div>
      )}
      {zoom && (
        <div role="dialog" aria-modal="true" aria-label="Penampil gambar" onClick={() => setZoom(false)}
          onKeyDown={(e) => { if (e.key === "Escape") setZoom(false); if (e.key === "ArrowLeft") setI((n) => Math.max(0, n - 1)); if (e.key === "ArrowRight") setI((n) => Math.min(images.length - 1, n + 1)); }}
          className="fixed inset-0 z-[70] grid place-items-center bg-black/85 p-4">
          {/* seluruh gambar harus terlihat: dibatasi ke ukuran layar, tanpa dipotong */}
          <img src={images[i]} alt={`Gambar ${i + 1} dari ${images.length}`} onClick={(e) => e.stopPropagation()} className="h-auto max-h-[92dvh] w-auto max-w-[92vw] rounded-lg object-contain" />
          {i > 0 && <button onClick={(e) => { e.stopPropagation(); setI(i - 1); }} aria-label="Gambar sebelumnya" className="lg-clear absolute left-4 top-1/2 grid size-12 -translate-y-1/2 place-items-center rounded-full">{chev("M15 5l-7 7 7 7")}</button>}
          {i < images.length - 1 && <button onClick={(e) => { e.stopPropagation(); setI(i + 1); }} aria-label="Gambar berikutnya" className="lg-clear absolute right-4 top-1/2 grid size-12 -translate-y-1/2 place-items-center rounded-full">{chev("M9 5l7 7-7 7")}</button>}
          {images.length > 1 && <span className="lg-clear absolute bottom-4 left-1/2 -translate-x-1/2 rounded-full px-3 py-1 text-sm font-semibold">{i + 1} / {images.length}</span>}
          <button autoFocus onClick={() => setZoom(false)} aria-label="Tutup" className="lg-clear absolute right-4 top-4 size-11 rounded-full">✕</button>
        </div>
      )}
    </div>
  );
}
