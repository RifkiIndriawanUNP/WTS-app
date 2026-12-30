"use client";
import { useRouter } from "next/navigation";
import { useProfiles } from "@/features/profile/hooks/useProfiles";
import { useEffect, useState } from "react";
import { ago, formatPrice, type Product } from "../domain/product";

type Props = { product: Product; liked: boolean; onLike: () => void; onClose: () => void };

export function ProductDetail({ product: p, liked, onLike, onClose }: Props) {
  const [slide, setSlide] = useState(0);
  const [expanded, setExpanded] = useState(false);
  const [notice, setNotice] = useState("");
  const router = useRouter();
  const { hrefByName } = useProfiles();
  const sellerHref = hrefByName(p.seller.name);
  // barang terjual atau milik sendiri (id "u...") tidak bisa di-chat
  const locked = p.status === "Terjual" || p.id.startsWith("u");
  const chat = (extra: string) => router.push(`/chat/market/${p.id}?produk=${p.id}${extra}`);
  const find = (key: string, value: string) => router.push(`/market/search?${new URLSearchParams({ [key]: value })}`);
  const move = (d: number) => setSlide((s) => Math.min(Math.max(s + d, 0), p.images.length - 1));

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => e.key === "Escape" && onClose();
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [onClose]);

  const arrow = "absolute top-1/2 grid size-11 -translate-y-1/2 place-items-center rounded-full bg-white/75 text-2xl backdrop-blur-md";

  return (
    <div className="fixed inset-0 z-50 grid place-items-center glass-backdrop p-4" onClick={onClose}>
      <div
        role="dialog"
        aria-modal="true"
        aria-label={p.title}
        onClick={(e) => e.stopPropagation()}
        className="grid max-h-[96vh] w-full max-w-[1100px] overflow-y-auto rounded-3xl glass-panel md:h-[min(740px,96vh)] md:grid-cols-[522px_1fr]"
      >
        <div className="relative m-3 min-h-72 overflow-hidden rounded-2xl bg-slate-200">
          <img src={p.images[slide]} alt="" className="absolute inset-0 size-full scale-125 object-cover opacity-70 blur-2xl" />
          <img key={slide} src={p.images[slide]} alt={p.title} className="absolute inset-0 size-full object-contain" />
          {slide > 0 && (
            <button onClick={() => move(-1)} aria-label="Foto sebelumnya" className={`${arrow} left-4`}>‹</button>
          )}
          {slide < p.images.length - 1 && (
            <button onClick={() => move(1)} aria-label="Foto berikutnya" className={`${arrow} right-4`}>›</button>
          )}
          {p.images.length > 1 && (
            <div className="absolute bottom-10 left-1/2 flex -translate-x-1/2 gap-1.5 rounded-full bg-slate-900/35 p-1.5 backdrop-blur-md">
              {p.images.map((_, i) => (
                <span key={i} className={`h-1.5 rounded-full bg-white ${i === slide ? "w-6" : "w-1.5"}`} />
              ))}
            </div>
          )}
        </div>

        <div className="flex min-h-0 flex-col p-6">
          <div className="flex items-center gap-3 text-xs">
            <button onClick={() => find("Jenis", p.type)} className="glass-btn rounded-full px-3 py-1.5 font-bold text-orange-700">
              {p.type === "Sewa" ? "SEWA" : "DIJUAL"}
            </button>
            {p.negotiable && (
              <button onClick={() => find("Penawaran", "Bisa nego")} className="glass-btn rounded-full px-3 py-1.5 font-semibold">Bisa nego</button>
            )}
            <span className="text-slate-500">{ago(p.ageHours)}</span>
            <button onClick={onLike} aria-pressed={liked} className="glass-btn ml-auto rounded-full px-3 py-1.5 text-sm font-semibold">
              <span className={liked ? "text-red-500" : ""}>{liked ? "♥" : "♡"}</span> {p.likes + (liked ? 1 : 0)}
            </button>
          </div>

          <div className="min-h-0 flex-1 overflow-y-auto">
            <h2 className="mt-2 text-[22px] leading-7 font-bold">{p.title}</h2>
            <p className="mt-1 text-2xl font-extrabold text-orange-600">{formatPrice(p)}</p>
            <div className="mt-3 grid grid-cols-3 gap-2.5">
              {[["Kondisi", p.condition, "Kondisi"], ["Kategori", p.category, "Kategori"], ["Serah terima", p.pickup, "Titik COD"]].map(([k, v, key]) => (
                <button key={k} onClick={() => find(key, v)} className="glass-btn rounded-xl p-3 text-left">
                  <span className="block text-xs text-slate-500">{k}</span>
                  <span className="text-sm font-bold">{v} ›</span>
                </button>
              ))}
            </div>
            <h3 className="mt-6 text-base font-bold">Deskripsi</h3>
            <p className={`mt-2 text-base leading-normal text-slate-600 ${expanded ? "" : "line-clamp-3"}`}>{p.description}</p>
            <button onClick={() => setExpanded(!expanded)} className="text-sm font-semibold text-blue-600">
              {expanded ? "Lebih sedikit" : "Selengkapnya"}
            </button>
            {p.defect && (
              <p className="mt-3 rounded-xl bg-amber-50 p-3 text-sm"><b>Kekurangan produk:</b> {p.defect}</p>
            )}
            <button type="button" disabled={!sellerHref} onClick={() => sellerHref && router.push(sellerHref)} aria-label={`Lihat profil ${p.seller.name}`} className="mt-4 flex w-full items-center gap-3 rounded-2xl bg-white/60 p-3.5 text-left">
              <span className="grid size-12 place-items-center rounded-full bg-blue-100 text-sm font-bold text-blue-600">
                {p.seller.name.split(" ").map((w) => w[0]).join("")}
              </span>
              <div>
                <p className="text-sm font-bold">{p.seller.name} <span className="text-blue-600">✔</span></p>
                <p className="text-xs text-slate-500">{p.seller.info} · Mahasiswa terverifikasi</p>
              </div>
            </button>
          </div>

          <p role="status" className="min-h-5 text-right text-xs text-slate-500">{notice}</p>
          <div className="flex justify-end gap-2.5 pt-3">
            <button disabled={locked} onClick={() => chat("&tawar=1")} className="glass-btn disabled:opacity-40 rounded-full px-8 py-3 text-sm font-semibold text-blue-600">Tawar</button>
            <button disabled={locked} onClick={() => chat("")} className="rounded-full disabled:opacity-40 bg-gradient-to-r from-blue-500 to-blue-700 px-12 py-3 text-sm font-semibold text-white">Chat Penjual</button>
          </div>
        </div>
      </div>
    </div>
  );
}
