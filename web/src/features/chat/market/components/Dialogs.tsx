"use client";
import { useState } from "react";
import { Overlay } from "@/shared/overlay/Overlay";

const pickups = ["Perpustakaan", "Lobby Gedung", "Kantin", "Taman Kampus", "Masjid Kampus", "Luar Kampus"];
const field = "w-full rounded-xl bg-white/70 px-3 py-2.5 text-base";

export function OfferDialog({ start, onSend, onClose }: { start: number; onSend: (price: number, time: string, place: string) => void; onClose: () => void }) {
  const [price, setPrice] = useState(String(start));
  const [time, setTime] = useState("");
  const [place, setPlace] = useState(pickups[0]);
  const [error, setError] = useState("");
  const submit = () => {
    const n = Number(price);
    const t = new Date(time).getTime();
    if (!n || n > 100_000_000) return setError("Isi harga, maksimal Rp 100.000.000.");
    if (!(t > Date.now() && t < Date.now() + 7 * 864e5)) return setError("Pilih waktu dalam 7 hari ke depan.");
    onSend(n, time, place);
    onClose();
  };
  return (
    <Overlay title="Ajukan kesepakatan" subtitle="Harga, waktu, dan tempat disetujui sekaligus." onClose={onClose}>
      <label className="mt-4 block text-sm font-bold">Harga (Rp)
        <input inputMode="numeric" value={price} onChange={(e) => setPrice(e.target.value.replace(/\D/g, ""))} className={field} />
      </label>
      <label className="mt-3 block text-sm font-bold">Waktu
        <input type="datetime-local" value={time} onChange={(e) => setTime(e.target.value)} className={field} />
      </label>
      <label className="mt-3 block text-sm font-bold">Tempat
        <select value={place} onChange={(e) => setPlace(e.target.value)} className={field}>{pickups.map((p) => <option key={p}>{p}</option>)}</select>
      </label>
      <p role="alert" className="mt-2 min-h-4 text-xs font-semibold text-red-600">{error}</p>
      <button onClick={submit} className="mt-2 w-full rounded-full bg-blue-600 py-3 text-sm font-semibold text-white">Kirim kesepakatan</button>
    </Overlay>
  );
}

export function ReasonDialog({ title, reasons, onPick, onClose }: { title: string; reasons: string[]; onPick: (r: string) => void; onClose: () => void }) {
  return (
    <Overlay title={title} onClose={onClose}>
      <div className="mt-4 flex flex-col gap-2">
        {reasons.map((r) => <button key={r} onClick={() => { onPick(r); onClose(); }} className="glass-btn rounded-full py-3 text-sm font-semibold">{r}</button>)}
      </div>
    </Overlay>
  );
}
