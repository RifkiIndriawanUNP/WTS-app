"use client";
import { usePathname, useRouter, useSearchParams } from "next/navigation";
import { useEffect, useRef, useState } from "react";
import { useStored } from "@/core/storage/useStored";
import { formatRupiah, useProducts } from "@/features/market";
import { useProfiles } from "@/features/profile/hooks/useProfiles";
import { AppShell } from "@/shared/layout/AppShell";
import { activeOffer, cancel, offer, openRoom, read, reject, send, useRooms } from "../data/store";
import { OfferCard, StatusCard, Stepper } from "./Cards";
import { OfferDialog, ReasonDialog } from "./Dialogs";

const quickDefault = ["Harga masih bisa nego?", "Saya sampai 5 menit lagi", "Saya sudah sampai", "Terima kasih kak"];
const stageLabel = { nego: "Negosiasi", agreed: "Terjadwal", otw: "Berangkat", arrived: "Sampai", sold: "Terjual", cancelled: "Dibatalkan" };
const item = "block w-full rounded-lg px-3 py-2 text-left text-sm hover:bg-white";
const Avatar = ({ name }: { name: string }) => (
  <span className="grid size-10 shrink-0 place-items-center rounded-full bg-blue-100 text-xs font-bold text-blue-700">{name.split(" ").map((w) => w[0]).join("").slice(0, 2)}</span>
);

export function ChatView() {
  const router = useRouter();
  const params = useSearchParams();
  const id = usePathname().split("/")[3];
  const rooms = useRooms();
  const products = useProducts();
  const { hrefByName } = useProfiles();
  const [tab, setTab] = useState("Semua");
  const [search, setSearch] = useState("");
  const [text, setText] = useState("");
  const [menu, setMenu] = useState("");
  const [dialog, setDialog] = useState("");
  const [notice, setNotice] = useState("");
  const [quick, saveQuick] = useStored("wts.quick_replies", quickDefault);
  const list = useRef<HTMLDivElement>(null);
  const room = rooms.find((r) => r.id === id);
  const product = products.find((p) => p.id === room?.productId);
  const from = params.get("produk");
  const wantsOffer = params.get("tawar") === "1";

  const say = (t: string) => { setNotice(t); setMenu(""); setTimeout(() => setNotice(""), 2500); };
  const open = (rid: string) => window.history.pushState(null, "", `/chat/market/${rid}`);

  // datang dari tombol "Chat Penjual" / "Tawar" di detail produk
  useEffect(() => {
    const p = products.find((x) => x.id === from);
    if (!p) return;
    openRoom(p.id, p.seller.name);
    window.history.replaceState(null, "", `/chat/market/${p.id}${wantsOffer ? "?tawar=1" : ""}`);
  }, [from, wantsOffer, products]);
  useEffect(() => {
    if (!room) return;
    read(room.id);
    list.current?.scrollTo({ top: list.current.scrollHeight, behavior: "smooth" });
  }, [room]);

  const canDeal = room?.stage === "nego" || room?.stage === "agreed";
  const price = room ? activeOffer(room)?.offer?.price ?? product?.price ?? 0 : 0;
  const dialogNow = dialog || (wantsOffer && canDeal ? "offer" : "");
  const closeDialog = () => { setDialog(""); if (wantsOffer && room) window.history.replaceState(null, "", `/chat/market/${room.id}`); };
  const submit = () => { if (room && text.trim()) { send(room.id, text.trim()); setText(""); } };
  const actions: [string, () => void][] = room
    ? [
        ["Lihat produk", () => router.push(`/market/${room.productId}`)],
        ...(room.stage !== "cancelled" && room.stage !== "sold" ? ([["Batalkan transaksi", () => setDialog("cancel")]] as [string, () => void][]) : []),
        ...["Lihat profil", "Laporkan penipuan", "Blokir"].map((a): [string, () => void] => [a, () => say(`Fitur ${a} belum tersedia.`)]),
      ]
    : [];

  return (
    <AppShell full>
      <div>
        <div className="grid h-[calc(100dvh-4.5rem)] grid-rows-[minmax(0,1fr)] overflow-hidden bg-white/40 md:h-dvh md:grid-cols-[280px_1fr] lg:grid-cols-[330px_1fr]">
          <aside className={`min-h-0 flex-col bg-white/70 p-4 ${room ? "hidden md:flex" : "flex"}`}>
            <div className="grid grid-cols-3 gap-1">
              {["Semua", "Pribadi", "Market"].map((t) => <button key={t} onClick={() => setTab(t)} className={`rounded-full py-2 text-sm font-semibold ${tab === t ? "bg-blue-600 text-white" : ""}`}>{t}</button>)}
            </div>
            <input value={search} onChange={(e) => setSearch(e.target.value)} placeholder="Cari percakapan" aria-label="Cari percakapan" className="mt-3 rounded-full bg-slate-200/60 px-4 py-2 text-base" />
            <div className="mt-2 min-h-0 flex-1 overflow-y-auto">
              {tab === "Pribadi" ? (
                <p className="p-6 text-center text-sm text-slate-500">Chat pribadi belum tersedia. Fitur ini belum digarap.</p>
              ) : (
                rooms.filter((r) => r.name.toLowerCase().includes(search.toLowerCase())).map((r) => {
                  const last = r.messages[r.messages.length - 1];
                  return (
                    <button key={r.id} onClick={() => open(r.id)} className={`flex w-full gap-3 rounded-2xl p-3 text-left ${r.id === id ? "bg-blue-100/80" : ""}`}>
                      <Avatar name={r.name} />
                      <span className="min-w-0 flex-1">
                        <span className="flex justify-between text-sm font-bold">{r.name}<span className="text-xs font-normal text-slate-500">{last.at}</span></span>
                        <span className="flex gap-1 text-[11px] font-semibold"><span className="rounded-full bg-orange-100 px-2 text-orange-700">{r.role}</span><span className="rounded-full bg-amber-100 px-2 text-amber-700">{stageLabel[r.stage]}</span></span>
                        <span className="flex justify-between gap-2 text-xs text-slate-500">
                          <span className={`truncate ${r.typing ? "text-blue-600" : ""}`}>{r.typing ? "Sedang mengetik..." : last.text ?? "Kesepakatan"}</span>
                          {r.unread > 0 && <span className="rounded-full bg-blue-600 px-1.5 text-white">{r.unread}</span>}
                        </span>
                      </span>
                    </button>
                  );
                })
              )}
            </div>
          </aside>

          {!room || !product ? (
            <p className="hidden place-self-center text-sm text-slate-500 md:block">Pilih percakapan untuk mulai.</p>
          ) : (
            <section className="flex min-h-0 min-w-0 flex-col gap-2 p-2 sm:gap-3 sm:p-4">
              <header className="flex items-center gap-3">
                <button onClick={() => window.history.pushState(null, "", "/chat")} aria-label="Kembali" className="glass-btn size-10 rounded-full md:hidden">‹</button>
                <button onClick={() => { const h = hrefByName(room.name); if (h) router.push(h); else say("Profil belum tersedia."); }} aria-label={`Lihat profil ${room.name}`} className="glass flex flex-1 items-center gap-3 rounded-full p-2 text-left">
                  <Avatar name={room.name} />
                  <p className="text-sm font-bold">{room.name}<span className="block text-xs font-normal text-emerald-600">Sedang aktif</span></p>
                </button>
                <div className="relative">
                  <button onClick={() => setMenu(menu === "more" ? "" : "more")} aria-label="Menu chat" className="glass-btn size-12 rounded-full text-xl">⋮</button>
                  {menu === "more" && (
                    <div className="glass-menu absolute right-0 top-full z-20 mt-2 w-52 rounded-2xl p-2">
                      {actions.map(([label, run]) => <button key={label} onClick={() => { setMenu(""); run(); }} className={item}>{label}</button>)}
                    </div>
                  )}
                </div>
              </header>
              <div className="grid gap-2 sm:gap-3 xl:grid-cols-2">
                <button onClick={() => router.push(`/market/${product.id}`)} className="glass flex items-center gap-3 rounded-2xl p-3 text-left">
                  <img src={product.images[0]} alt="" className="size-12 rounded-lg object-cover" />
                  <span className="min-w-0 flex-1 text-sm"><span className="block truncate font-semibold">{product.title}</span><b className="text-orange-600">{formatRupiah(price)}</b></span>
                  <span className="rounded-full bg-amber-100 px-3 py-1 text-xs font-semibold text-amber-700">{stageLabel[room.stage]}</span>
                </button>
                <Stepper room={room} />
              </div>

              <div ref={list} className="flex min-h-0 flex-1 flex-col gap-2 overflow-y-auto">
                {room.messages.map((m) => (
                  <div key={m.id} className={`flex ${m.from === "me" ? "justify-end" : m.from === "system" ? "justify-center" : ""}`}>
                    {m.offer ? (
                      <OfferCard m={m} room={room} base={product.price} onEdit={() => setDialog("offer")} onReject={() => setDialog("reject")} />
                    ) : m.from === "system" ? (
                      <p className="rounded-full bg-slate-200/70 px-3 py-1 text-center text-xs">{m.text}</p>
                    ) : (
                      <p className={`max-w-xs rounded-2xl px-4 py-2 text-base ${m.from === "me" ? "bg-blue-600 text-white" : "bg-white"}`}>{m.text}<span className="ml-2 text-[11px] opacity-70">{m.at}</span></p>
                    )}
                  </div>
                ))}
                <StatusCard room={room} onEdit={() => setDialog("offer")} onIssue={say} />
                {room.typing && <p className="text-xs text-blue-600">Sedang mengetik...</p>}
              </div>

              {room.stage === "cancelled" ? (
                <p className="rounded-full bg-slate-200/70 py-3 text-center text-sm">Transaksi dibatalkan. Tidak bisa kirim pesan baru.</p>
              ) : (
                <>
                  <div className="flex shrink-0 gap-2 overflow-x-auto">
                    {quick.map((q) => <button key={q} onClick={() => send(room.id, q)} className="glass-btn shrink-0 rounded-full px-3 py-1.5 text-xs">{q}</button>)}
                    <button onClick={() => { if (!text.trim()) return say("Ketik dulu pesannya, lalu tekan tombol ini."); saveQuick([...new Set([...quick, text.trim()])]); }} className="shrink-0 text-xs font-semibold text-blue-600">+ Simpan balasan cepat</button>
                  </div>
                  <form onSubmit={(e) => { e.preventDefault(); submit(); }} className="relative flex gap-3">
                    <button type="button" onClick={() => setMenu(menu === "add" ? "" : "add")} aria-label="Lampiran" className="glass-btn size-11 shrink-0 rounded-full text-xl">+</button>
                    {menu === "add" && (
                      <div className="glass-menu absolute bottom-full left-0 z-20 mb-2 w-52 rounded-2xl p-2">
                        {["Ajukan kesepakatan", "Foto", "Kontak WA", "Tautan"].map((a) => (
                          <button type="button" key={a} className={item} onClick={() => {
                            if (a !== "Ajukan kesepakatan") return say(`Fitur ${a} belum tersedia.`);
                            setMenu("");
                            if (canDeal) setDialog("offer");
                            else say("Kesepakatan sudah tidak bisa diubah.");
                          }}>{a}</button>
                        ))}
                      </div>
                    )}
                    <input value={text} maxLength={1000} onChange={(e) => setText(e.target.value)} placeholder="Tambah komentar..." aria-label="Pesan" className="min-w-0 flex-1 rounded-full bg-white px-5 text-base" />
                    <button disabled={!text.trim()} aria-label="Kirim" className="size-11 shrink-0 rounded-full bg-blue-600 text-white disabled:opacity-40">➤</button>
                  </form>
                </>
              )}
            </section>
          )}
        </div>
      </div>
      {room && product && dialogNow === "offer" && <OfferDialog start={price} onClose={closeDialog} onSend={(n, t, p) => offer(room.id, n, t, p, product.price)} />}
      {room && dialogNow === "reject" && <ReasonDialog title="Tolak kesepakatan ini?" reasons={["Harga terlalu rendah", "Barang sudah ada yang pegang", "Saya batal menjual"]} onClose={closeDialog} onPick={(r) => reject(room.id, r)} />}
      {room && dialogNow === "cancel" && <ReasonDialog title="Batalkan transaksi?" reasons={["Tidak jadi membeli/menjual", "Harga tidak cocok", "Lawan bicara tidak responsif", "Barang tidak sesuai", "Lainnya"]} onClose={closeDialog} onPick={(r) => cancel(room.id, r)} />}
      {notice && <p role="status" className="glass fixed bottom-24 left-1/2 z-[60] -translate-x-1/2 rounded-full px-5 py-2.5 text-sm font-semibold">{notice}</p>}
    </AppShell>
  );
}
