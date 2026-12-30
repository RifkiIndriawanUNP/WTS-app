"use client";
import { formatRupiah } from "@/features/market";
import { activeOffer, approve, arrive, depart, rate, sold, themArrive } from "../data/store";
import type { Msg, Room } from "../domain/types";

export const when = (t: string) => new Date(t).toLocaleString("id-ID", { weekday: "short", day: "numeric", month: "short", hour: "2-digit", minute: "2-digit" });
const blue = "flex-1 rounded-full bg-blue-600 px-4 py-2 text-sm font-semibold text-white";
const line = "flex-1 rounded-full border border-blue-600 px-4 py-2 text-sm font-semibold text-blue-600";
const card = "w-full max-w-md shrink-0 rounded-2xl bg-white p-4 shadow-sm";

export function Stepper({ room: r }: { room: Room }) {
  const off = r.stage === "cancelled";
  const agreed = r.stage !== "nego" && !off;
  const count = (x: Room["arrived"]) => Number(!!x.me) + Number(!!x.them);
  const all = r.stage === "sold";
  const done = [agreed, all || count(r.departed) === 2, all || count(r.arrived) === 2, all];
  const sub = [agreed ? "2/2" : activeOffer(r) ? "1/2" : "", `${count(r.departed)}/2`, `${count(r.arrived)}/2`, ""];
  const current = off ? -1 : done.indexOf(false);
  return (
    <ol className="glass flex justify-between rounded-2xl p-3 text-center">
      {["Sepakat", "Berangkat", "Sampai", "Terjual"].map((label, i) => (
        <li key={label} className="flex-1 text-xs font-semibold">
          <span className={`mx-auto mb-1 grid size-8 place-items-center rounded-full border-2 transition-colors ${!off && done[i] ? "border-emerald-500 bg-emerald-500 text-white" : i === current ? "border-amber-500 bg-amber-100" : "border-slate-200 bg-white"}`}>
            {!off && done[i] ? "✓" : ""}
          </span>
          {label}<span className="block font-normal text-slate-500">{sub[i]}</span>
        </li>
      ))}
    </ol>
  );
}

export function OfferCard({ m, room, base, onEdit, onReject }: { m: Msg; room: Room; base: number; onEdit: () => void; onReject: () => void }) {
  const o = m.offer!;
  const mine = m.from === "me";
  if (o.status !== "pending") {
    const label = o.status === "accepted" ? "Disepakati" : o.status === "countered" ? "Ditawar balik" : `Ditolak: ${o.reason}`;
    return (
      <div className="flex w-full max-w-sm items-center justify-between gap-3 rounded-2xl border border-dashed border-blue-300 bg-white/80 p-3">
        <p className="text-xs text-slate-500">{mine ? "Kamu" : room.name} menawar<b className="block text-base text-slate-900">{formatRupiah(o.price)}</b></p>
        <span className={`rounded-full px-3 py-1 text-xs font-semibold ${o.status === "rejected" ? "bg-red-100 text-red-600" : "bg-slate-100"}`}>{label}</span>
      </div>
    );
  }
  return (
    <div className={card}>
      <p className="flex justify-between text-sm font-bold text-amber-700">Kesepakatan {mine ? "darimu" : `dari ${room.name}`}<span className="text-xs font-normal text-slate-500">Berlaku 24 jam</span></p>
      <dl className="mt-3 grid grid-cols-[72px_1fr] gap-y-2 text-sm">
        <dt className="text-slate-500">Harga</dt><dd className="font-bold">{formatRupiah(o.price)} {o.price !== base && <s className="font-normal text-slate-400">{formatRupiah(base)}</s>}</dd>
        <dt className="text-slate-500">Waktu</dt><dd className="font-bold">{when(o.time)}</dd>
        <dt className="text-slate-500">Tempat</dt><dd className="font-bold">{o.place}</dd>
      </dl>
      <p className="mt-3 flex flex-wrap gap-2 text-xs font-semibold">
        <span className="rounded-full bg-emerald-100 px-3 py-1 text-emerald-700">✓ {mine ? "Kamu" : room.name} · setuju</span>
        <span className="rounded-full bg-amber-100 px-3 py-1 text-amber-700">{mine ? room.name : "Kamu"} · menunggu</span>
      </p>
      {!mine && (
        <>
          <div className="mt-3 flex gap-2"><button onClick={onEdit} className={line}>Ubah</button><button onClick={() => approve(room.id)} className={blue}>✓ Setujui</button></div>
          <button onClick={onReject} className="mt-2 w-full text-sm font-semibold text-red-600">Tolak kesepakatan</button>
        </>
      )}
    </div>
  );
}

export function StatusCard({ room: r, onEdit, onIssue }: { room: Room; onEdit: () => void; onIssue: (t: string) => void }) {
  const deal = activeOffer(r)?.offer;
  if (r.stage === "nego" || r.stage === "cancelled") return null;
  if (r.stage === "sold")
    return (
      <div className={card}>
        <p className="font-bold">Transaksi selesai</p>
        <p className="mt-1 text-xs text-slate-500">Masalah bisa diajukan dalam 24 jam.</p>
        <button onClick={() => onIssue("Fitur ajukan masalah belum tersedia.")} className="mt-2 text-sm font-semibold text-blue-600">Ajukan masalah</button>
        <p className="mt-2 text-sm font-semibold">{r.rating ? "Terima kasih atas penilaianmu!" : "Beri penilaian"}</p>
        {[1, 2, 3, 4, 5].map((n) => <button key={n} aria-label={`${n} bintang`} onClick={() => rate(r.id, n)} className={`text-2xl ${n <= (r.rating ?? 0) ? "text-amber-500" : "text-slate-300"}`}>★</button>)}
      </div>
    );
  return (
    <div className={card}>
      {r.stage === "agreed" && (
        <>
          <p className="font-bold">Jadwal COD</p>
          <p className="text-sm">{deal && `${when(deal.time)} · ${deal.place}`}</p>
          <p className="mt-1 text-xs text-slate-500">Pengingat H-1 dan 1 jam sebelum. Aslinya Berangkat aktif 1 jam sebelum jadwal; di simulasi langsung aktif.</p>
          <div className="mt-3 flex gap-2"><button onClick={onEdit} className={line}>Ubah jadwal</button><button onClick={() => depart(r.id)} className={blue}>Berangkat</button></div>
        </>
      )}
      {r.stage === "otw" && (
        <>
          <p className="font-bold">{r.departed.them ? "Kalian sedang menuju titik temu" : "Kamu sudah berangkat, OTW"}</p>
          <button onClick={() => arrive(r.id)} className={`${blue} mt-3 w-full`}>Saya sudah sampai</button>
        </>
      )}
      {r.stage === "arrived" && !r.arrived.them && (
        <>
          <p className="font-bold">Menunggu lawan bicara (maks 15 menit)</p>
          <button onClick={() => themArrive(r.id)} className={`${line} mt-3 w-full`}>Simulasikan dia sampai</button>
        </>
      )}
      {r.stage === "arrived" && r.arrived.them && (
        <>
          <p className="font-bold">Kalian sudah bertemu</p>
          <p className="text-xs text-slate-500">Konfirmasi setelah pembayaran diterima.</p>
          <button onClick={() => sold(r.id)} className={`${blue} mt-3 w-full`}>{r.role === "Jual" ? "Pembayaran diterima" : "Simulasikan penjual konfirmasi"}</button>
        </>
      )}
    </div>
  );
}
