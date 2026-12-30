"use client";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { activeOffer, arrive, cancel, depart, sold, useRooms } from "@/features/chat/market/data/store";
import type { Room } from "@/features/chat/market/domain/types";
import { useProducts } from "@/features/market/data/store";
import { formatRupiah } from "@/features/market/domain/product";
import { FloatingPanel } from "@/shared/layout/FloatingPanel";
import { Overlay } from "@/shared/overlay/Overlay";

const phases: Record<string, Room["stage"][]> = { Berlangsung: ["nego", "agreed", "otw", "arrived"], Selesai: ["sold"], Dibatalkan: ["cancelled"] };
const when = (t: string) => new Date(t).toLocaleString("id-ID", { weekday: "short", day: "numeric", month: "short", hour: "2-digit", minute: "2-digit" });
const reasons = ["Tidak jadi membeli/menjual", "Harga tidak cocok", "Lawan bicara tidak responsif", "Barang tidak sesuai", "Lainnya"];

export function TransactionPanel({ onClose }: { onClose: () => void }) {
  const router = useRouter();
  const rooms = useRooms();
  const products = useProducts();
  const [tab, setTab] = useState("Semua");
  const [phase, setPhase] = useState("Berlangsung");
  const [menu, setMenu] = useState("");
  const [cancelling, setCancelling] = useState("");

  const list = rooms.filter((r) => phases[phase].includes(r.stage) && (tab === "Semua" || (tab === "Beli" ? r.role === "Beli" : r.role === "Jual")));
  const go = (id: string) => { onClose(); router.push(`/chat/market/${id}`); };

  return (
    <FloatingPanel title="Transaksi" onClose={onClose}>
      <div className="glass-btn mt-3 grid grid-cols-3 gap-1 rounded-full p-1">
        {["Semua", "Beli", "Jual"].map((t) => <button key={t} onClick={() => setTab(t)} aria-pressed={tab === t} className={`rounded-full py-1.5 text-sm font-semibold ${tab === t ? "bg-[var(--accent)] text-white" : ""}`}>{t}</button>)}
      </div>
      <div className="mt-2 flex items-center justify-between text-xs font-semibold">
        <span>{list.length} Barang</span>
        <select value={phase} onChange={(e) => setPhase(e.target.value)} aria-label="Status transaksi" className="glass-btn rounded-lg px-2 py-1 text-xs font-semibold">{Object.keys(phases).map((p) => <option key={p}>{p}</option>)}</select>
      </div>
      <div className="mt-2 flex min-h-0 flex-1 flex-col gap-3 overflow-y-auto pr-1">
        {list.length === 0 && <p className="py-10 text-center text-sm text-slate-600">Belum ada transaksi. Transaksi dari chat market akan muncul di sini.</p>}
        {list.map((r) => {
          const p = products.find((x) => x.id === r.productId);
          if (!p) return null;
          const offer = activeOffer(r)?.offer;
          const pending = r.stage === "nego" && offer?.status === "pending";
          const step = r.stage === "sold" ? 4 : r.stage === "arrived" ? 2 : r.stage === "otw" ? 1 : r.stage === "agreed" ? 1 : 0;
          const reached = [r.stage === "agreed" || r.stage === "otw" || r.stage === "arrived" || r.stage === "sold", r.stage === "otw" || r.stage === "arrived" || r.stage === "sold", r.stage === "arrived" || r.stage === "sold", r.stage === "sold"];
          const chip = r.stage === "sold" ? ["Terjual", "bg-emerald-100 text-emerald-700"] : r.stage === "cancelled" ? ["Dibatalkan", "bg-red-100 text-red-600"] : pending ? ["Menunggu jawaban", "bg-amber-100 text-amber-700"] : r.stage === "nego" ? ["Negosiasi", "bg-amber-100 text-amber-700"] : ["Terjadwal", "bg-blue-100 text-blue-700"];
          const info = r.stage === "cancelled" ? "Transaksi dibatalkan" : r.stage === "sold" ? "Produk terjual" : pending ? "Kesepakatanmu berlaku 24 jam" : offer && r.stage !== "nego" ? `${when(offer.time)} · ${offer.place}` : "Negosiasi berlangsung";
          const cod = r.stage === "agreed" ? ["Saya berangkat", () => depart(r.id)] : r.stage === "otw" ? ["Saya sudah sampai", () => arrive(r.id)] : r.stage === "arrived" && r.arrived.them ? ["Tandai terjual", () => sold(r.id)] : null;
          void step;
          return (
            <article key={r.id} className="rounded-2xl bg-white p-3 text-slate-900 shadow-sm">
              <div className="flex gap-3">
                <img src={p.images[0]} alt="" className="size-12 shrink-0 rounded-xl object-cover" />
                <div className="min-w-0 flex-1">
                  <p className="line-clamp-2 text-[13px] font-bold leading-4">{p.title}</p>
                  <p className="text-[11px] text-slate-500">{r.role === "Jual" ? "Jual" : "Beli"} · {r.name}</p>
                  <div className="flex items-center justify-between gap-2"><b className="text-sm text-orange-600">{formatRupiah(offer?.price ?? p.price)}</b><span className={`rounded-full px-2 py-0.5 text-[11px] font-semibold ${chip[1]}`}>{chip[0]}</span></div>
                </div>
              </div>
              <ol className="mt-3 flex justify-between text-center text-[10px] text-slate-500">
                {["Sepakat", "Berangkat", "Sampai", "Terjual"].map((s, i) => (
                  <li key={s} className="flex-1"><span className={`mx-auto mb-1 grid size-4 place-items-center rounded-full border-2 text-[9px] text-white ${r.stage !== "cancelled" && reached[i] ? "border-blue-600 bg-blue-600" : "border-slate-300 bg-white"}`}>{r.stage !== "cancelled" && reached[i] ? "✓" : ""}</span>{s}</li>
                ))}
              </ol>
              <button onClick={() => go(r.id)} className="mt-2 flex w-full items-center justify-between rounded-xl bg-slate-100 px-3 py-2 text-left text-xs">{info}<span aria-hidden>›</span></button>
              <div className="relative mt-2 flex gap-2 text-xs font-semibold">
                {pending ? (
                  <>
                    <button onClick={() => go(r.id)} className="flex-1 rounded-full bg-blue-50 py-2 text-blue-700">Lihat Tawaran</button>
                    <button onClick={() => setCancelling(r.id)} className="rounded-full border border-red-300 px-4 py-2 text-red-600">Batalkan</button>
                  </>
                ) : cod ? (
                  <>
                    <button onClick={() => go(r.id)} className="flex-1 rounded-full bg-slate-100 py-2">Chat {r.name.split(" ")[0]}</button>
                    <button onClick={() => setMenu(menu === r.id ? "" : r.id)} aria-expanded={menu === r.id} className="flex-1 rounded-full bg-blue-600 py-2 text-white">Update Status COD</button>
                    {menu === r.id && <div className="glass-menu absolute bottom-full right-0 z-10 mb-1 w-44 rounded-2xl p-1.5"><button onClick={() => { (cod[1] as () => void)(); setMenu(""); }} className="block w-full rounded-lg px-3 py-2 text-left hover:bg-white">{cod[0] as string}</button></div>}
                  </>
                ) : (
                  <button onClick={() => go(r.id)} className="w-full rounded-full bg-blue-50 py-2 text-blue-700">{r.stage === "sold" && !r.rating ? "Beri penilaian" : "Buka Chat"}</button>
                )}
              </div>
            </article>
          );
        })}
      </div>
      {cancelling && (
        <Overlay title="Batalkan transaksi?" onClose={() => setCancelling("")}>
          <div className="mt-4 flex flex-col gap-2">
            {reasons.map((x) => <button key={x} onClick={() => { cancel(cancelling, x); setCancelling(""); }} className="glass-btn rounded-full py-3 text-sm font-semibold">{x}</button>)}
          </div>
        </Overlay>
      )}
    </FloatingPanel>
  );
}
