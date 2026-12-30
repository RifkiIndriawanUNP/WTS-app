import { useSyncExternalStore } from "react";
import { setProductStatus } from "@/features/market/data/store";
import type { Msg, Offer, Room } from "../domain/types";

let seq = 100;
const now = () => new Date().toLocaleTimeString("id-ID", { hour: "2-digit", minute: "2-digit" });
const msg = (from: Msg["from"], text?: string, offer?: Offer): Msg => ({ id: seq++, from, text, offer, at: now() });
const soon = (days: number) => `${new Date(Date.now() + days * 864e5).toISOString().slice(0, 10)}T10:00`;
const room = (id: string, name: string, role: Room["role"], messages: Msg[], extra: Partial<Room> = {}): Room =>
  ({ id, productId: id, name, role, messages, stage: "nego", unread: 0, departed: {}, arrived: {}, ...extra });

const seed: Room[] = [
  room("m1", "Nadia Putri", "Beli", [
    msg("me", undefined, { price: 130000, time: soon(2), place: "Perpustakaan", status: "rejected", reason: "Harga terlalu rendah" }),
    msg("them", undefined, { price: 140000, time: soon(2), place: "Perpustakaan", status: "pending" }),
  ], { unread: 1 }),
  room("m2", "Berlin Camella", "Jual", [msg("them", "Kak, jadi ketemu ya?"), msg("me", "Jadi, sampai ketemu"),
    msg("them", undefined, { price: 85000, time: soon(1), place: "Kantin", status: "accepted" })], { stage: "agreed" }),
  room("m3", "Raka Pratama", "Beli", [msg("system", "Transaksi selesai.")], { stage: "sold" }),
];

let rooms = seed;
const listeners = new Set<() => void>();
const emit = () => listeners.forEach((cb) => cb());
const subscribe = (cb: () => void) => { listeners.add(cb); return () => void listeners.delete(cb); };
export const useRooms = () => useSyncExternalStore(subscribe, () => rooms, () => seed);

const get = (id: string) => rooms.find((r) => r.id === id)!;
const update = (id: string, extra: Partial<Room>) => { rooms = rooms.map((r) => (r.id === id ? { ...r, ...extra } : r)); emit(); };
const push = (id: string, m: Msg, extra: Partial<Room> = {}) => update(id, { ...extra, messages: [...get(id).messages, m] });
// simulasi lawan bicara: "mengetik" dulu, lalu bertindak (batal kalau transaksi sudah dibatalkan)
const them = (id: string, act: () => void) => {
  update(id, { typing: true });
  setTimeout(() => { update(id, { typing: false }); if (get(id).stage !== "cancelled") act(); }, 1500);
};
export const activeOffer = (r: Room) => [...r.messages].reverse().find((m) => m.offer && (m.offer.status === "pending" || m.offer.status === "accepted"));
const setOffers = (id: string, status: Offer["status"], reason?: string) =>
  get(id).messages.map((m) => (m.offer && (m.offer.status === "pending" || (status !== "accepted" && m.offer.status === "accepted")) ? { ...m, offer: { ...m.offer, status, reason } } : m));

export const openRoom = (productId: string, seller: string) => {
  // chat yang dibatalkan dimulai lagi dari awal
  if (rooms.some((r) => r.id === productId && r.stage !== "cancelled")) return;
  rooms = rooms.filter((r) => r.id !== productId);
  rooms = [room(productId, seller, "Beli", [msg("system", "Tips COD: bertemu di area kampus dan cek barang sebelum membayar.")]), ...rooms];
  emit();
};
export const read = (id: string) => { if (get(id).unread) update(id, { unread: 0 }); };

export const send = (id: string, text: string) => {
  push(id, msg("me", text));
  const t = text.toLowerCase();
  const reply = t.includes("nego") ? "Boleh, ajukan kesepakatan saja kak." : t.includes("sampai") ? "Oke, ditunggu ya." : t.includes("kasih") ? "Sama-sama kak!" : "Siap kak.";
  them(id, () => push(id, msg("them", reply)));
};

export const approve = (id: string, by: "me" | "them" = "me") => {
  update(id, { messages: setOffers(id, "accepted"), stage: "agreed" });
  push(id, msg("system", by === "me" ? "Kamu menyetujui kesepakatan." : "Lawan bicara menyetujui kesepakatan."));
  setProductStatus(get(id).productId, "Dipesan");
};
export const offer = (id: string, price: number, time: string, place: string, base: number) => {
  update(id, { messages: setOffers(id, "countered"), stage: "nego", departed: {}, arrived: {} });
  setProductStatus(get(id).productId, null);
  push(id, msg("me", undefined, { price, time, place, status: "pending" }));
  them(id, () => {
    if (price >= base * 0.85) return approve(id, "them");
    update(id, { messages: setOffers(id, "countered") });
    push(id, msg("them", undefined, { price: Math.round((price + base) / 2000) * 1000, time, place, status: "pending" }));
  });
};
export const reject = (id: string, reason: string) => {
  update(id, { messages: setOffers(id, "rejected", reason) });
  them(id, () => push(id, msg("them", "Oke kak, coba ajukan lagi ya.")));
};

export const depart = (id: string) => {
  push(id, msg("system", "Kamu berangkat."), { stage: "otw", departed: { me: true } });
  them(id, () => push(id, msg("system", "Lawan bicara berangkat."), { departed: { me: true, them: true } }));
};
export const arrive = (id: string) => push(id, msg("system", "Kamu sudah sampai."), { stage: "arrived", arrived: { me: true } });
export const themArrive = (id: string) => push(id, msg("system", "Lawan bicara sudah sampai."), { departed: { me: true, them: true }, arrived: { me: true, them: true } });
export const sold = (id: string) => {
  push(id, msg("system", "Pembayaran diterima. Transaksi selesai."), { stage: "sold" });
  setProductStatus(get(id).productId, "Terjual");
};
export const cancel = (id: string, reason: string) => {
  update(id, { messages: setOffers(id, "rejected", reason) });
  push(id, msg("system", `Transaksi dibatalkan: ${reason}.`), { stage: "cancelled" });
  setProductStatus(get(id).productId, null);
};
export const rate = (id: string, stars: number) => update(id, { rating: stars });
