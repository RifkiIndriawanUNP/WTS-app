"use client";
import { useState, type ReactNode } from "react";
import { Overlay } from "@/shared/overlay/Overlay";
import { addProduct } from "../data/store";
import { categories, products } from "../data/products";
import { formatRupiah } from "../domain/product";

const pickups = [...new Set(products.map((p) => p.pickup))];
const field = "w-full rounded-xl bg-white/70 px-3 py-2.5 text-base outline-orange-500";
const empty = { type: "Dijual", category: "", title: "", condition: "Second", defect: "", price: "", rentUnit: "hari", deposit: "", nego: "Bisa nego", description: "", pickup: "" };

function Section({ title, children }: { title: string; children: ReactNode }) {
  return (
    <div className="mt-4">
      <p className="mb-2 text-sm font-bold">{title}</p>
      {children}
    </div>
  );
}

function Chips({ options, value, onChange }: { options: string[]; value: string; onChange: (v: string) => void }) {
  return (
    <div className="flex flex-wrap gap-2">
      {options.map((o) => (
        <button type="button" key={o} aria-pressed={value === o} onClick={() => onChange(o)}
          className={`glass-btn rounded-full px-4 py-2 text-sm font-semibold ${value === o ? "glass-on" : ""}`}>{o}</button>
      ))}
    </div>
  );
}

export function SellOverlay({ onClose, onPosted }: { onClose: () => void; onPosted: () => void }) {
  const [form, setForm] = useState(empty);
  const [images, setImages] = useState<string[]>([]);
  const [agree, setAgree] = useState(false);
  const [step, setStep] = useState(1);
  const [error, setError] = useState("");
  const [leaving, setLeaving] = useState(false);
  const set = (key: keyof typeof empty) => (value: string) => {
    setForm((f) => ({ ...f, [key]: value }));
    setError("");
  };
  const digits = (v: string) => v.replace(/\D/g, "").slice(0, 9);
  const money = (v: string) => (v ? formatRupiah(Number(v)) : "");
  const rent = form.type === "Sewa";

  const addImages = (files: FileList | null) => {
    const picked = [...(files ?? [])];
    const valid = picked.filter((f) => /^image\/(jpeg|png|webp)$/.test(f.type) && f.size <= 5 * 1024 * 1024);
    setError(valid.length < picked.length ? "Hanya JPG, PNG, atau WebP maksimal 5 MB." : "");
    setImages((list) => [...list, ...valid.map((f) => URL.createObjectURL(f))].slice(0, 10));
  };

  const close = () => (form === empty && images.length === 0 ? onClose() : setLeaving(true));

  const next = () => {
    if (!form.category) return setError("Pilih kategori dulu.");
    if (!form.title.trim()) return setError("Nama barang wajib diisi.");
    if (!images.length) return setError("Minimal 1 foto.");
    if (form.condition === "Second" && !form.defect.trim()) return setError("Kekurangan barang second wajib diisi.");
    setError("");
    setStep(2);
  };

  const post = () => {
    const price = Number(form.price);
    if (!price || price > 100_000_000) return setError("Isi harga, maksimal Rp 100.000.000.");
    if (!form.description.trim()) return setError("Deskripsi wajib diisi.");
    if (!form.pickup) return setError("Pilih titik temu COD.");
    if (!agree) return setError("Centang pernyataan barang terlarang.");
    addProduct({
      id: `u${Date.now()}`, title: form.title.trim(), price, category: form.category,
      condition: form.condition === "Baru" ? "Baru" : "Second", type: rent ? "Sewa" : "Dijual",
      rentUnit: rent ? form.rentUnit : null, defect: form.condition === "Second" ? form.defect.trim() : null,
      description: form.description.trim(), pickup: form.pickup, negotiable: form.nego === "Bisa nego",
      images, likes: 0, ageHours: 0, seller: { name: "Alexander Draco", info: "Teknik Informatika '22" },
    });
    onPosted();
  };

  const card = "glass-card mt-4";
  const segment = (options: string[], value: string, onChange: (v: string) => void) => (
    <div className="grid grid-flow-col auto-cols-fr gap-1 rounded-full bg-white/40 p-1">
      {options.map((o) => (
        <button type="button" key={o} aria-pressed={value === o} onClick={() => onChange(o)}
          className={`rounded-full px-5 py-2 text-sm font-semibold ${value === o ? "bg-orange-700 text-white" : ""}`}>{o}</button>
      ))}
    </div>
  );
  const drop = (e: React.DragEvent) => { e.preventDefault(); addImages(e.dataTransfer.files); };
  const picker = (
    <input type="file" accept="image/jpeg,image/png,image/webp" multiple className="sr-only" onChange={(e) => { addImages(e.target.files); e.target.value = ""; }} />
  );

  return (
    <Overlay title="Jual Barang" wide onClose={close} badge={`Langkah ${step} dari 2`}
      subtitle={step === 1 ? "Lengkapi detail barang sebelum menentukan harga & titik COD." : "Tentukan harga, deskripsi, dan titik temu."}
      aside={
        <div className="glass-btn flex items-center gap-2 rounded-full py-1.5 pl-2 pr-4">
          <span className="grid size-9 place-items-center rounded-full bg-orange-700 text-xs font-bold text-white">AD</span>
          <span className="text-xs leading-4"><b className="block">Alexander Draco</b>Teknik Informatika ’22</span>
        </div>
      }>
      {step === 1 ? (
        <div className="grid content-start gap-x-6 md:grid-cols-[2fr_3fr]">
          <div>
            <div className={card} onDragOver={(e) => e.preventDefault()} onDrop={drop}>
              <p className="flex justify-between text-base font-bold">Foto Barang* <span className="text-sm font-normal">{images.length}/10 foto</span></p>
              {images.length === 0 ? (
                <label className="mt-3 flex h-52 cursor-pointer flex-col items-center justify-center gap-2 rounded-xl border-2 border-dashed border-white text-center focus-within:border-orange-600">
                  <span className="glass-btn grid size-14 place-items-center rounded-full">
                    <svg viewBox="0 0 24 24" className="size-6 text-orange-700" fill="none" stroke="currentColor" strokeWidth="1.8" aria-hidden><path d="M4 8h3l2-3h6l2 3h3v11H4zM12 17a3.5 3.5 0 100-7 3.5 3.5 0 000 7z" /></svg>
                  </span>
                  <span className="text-sm font-semibold">Klik atau seret foto ke sini</span>
                  <span className="text-xs">Maks. 10 foto · JPG, PNG, atau WebP</span>
                  {picker}
                </label>
              ) : (
                <div className="mt-3 grid grid-cols-3 gap-3">
                  {images.map((src, i) => (
                    <div key={src} className="relative aspect-square">
                      <img src={src} alt={`Foto ${i + 1}`} className="size-full rounded-xl object-cover" />
                      <button type="button" aria-label={`Hapus foto ${i + 1}`} onClick={() => setImages(images.filter((x) => x !== src))}
                        className="absolute -right-2 -top-2 size-6 rounded-full bg-slate-800 text-xs text-white">✕</button>
                      {i === 0 && <span className="absolute inset-x-1 bottom-1 rounded bg-white/85 text-center text-[11px] font-bold">Sampul</span>}
                    </div>
                  ))}
                  {images.length < 10 && (
                    <label className="grid aspect-square cursor-pointer place-items-center rounded-xl border-2 border-dashed border-white text-2xl focus-within:border-orange-600">+{picker}</label>
                  )}
                </div>
              )}
            </div>
            <div className={card}>
              <p className="mb-3 text-base font-bold">Tipe Transaksi*</p>
              {segment(["Dijual", "Sewa"], form.type, set("type"))}
            </div>
          </div>
          <div>
            <p className="mb-2 mt-4 text-base font-bold">Nama barang*</p>
            <input value={form.title} maxLength={100} onChange={(e) => set("title")(e.target.value)} placeholder="mis. Kalkulator Saintifik Casio fx-991EX" aria-label="Nama barang" className={field} />
            <div className={card}>
              <p className="mb-3 flex justify-between text-base font-bold">Kategori* <span className="text-sm font-normal">Pilih 1 kategori</span></p>
              <Chips options={categories.slice(1)} value={form.category} onChange={set("category")} />
            </div>
            <div className={card}>
              <div className="flex items-center justify-between gap-3">
                <p className="text-base font-bold">Kondisi*</p>
                <div className="w-52">{segment(["Second", "Baru"], form.condition, set("condition"))}</div>
              </div>
              {form.condition === "Second" && (
                <>
                  <p className="mb-2 mt-3 text-sm font-bold">Catatan kekurangan*</p>
                  <input value={form.defect} onChange={(e) => set("defect")(e.target.value)} placeholder="mis. baterai tahan 3 jam, ada goresan halus" aria-label="Kekurangan barang" className={field} />
                </>
              )}
            </div>
          </div>
        </div>
      ) : (
        <div className="grid content-start gap-x-6 md:grid-cols-2">
          <div className={card}>
            <Section title={rent ? "Harga sewa*" : "Harga jual*"}>
              <input inputMode="numeric" value={money(form.price)} onChange={(e) => set("price")(digits(e.target.value))} placeholder="Rp 0" aria-label="Harga" className={field} />
            </Section>
            {rent && (
              <>
                <Section title="Per"><Chips options={["hari", "minggu", "bulan", "semester"]} value={form.rentUnit} onChange={set("rentUnit")} /></Section>
                <Section title="Deposit (opsional)">
                  <input inputMode="numeric" value={money(form.deposit)} onChange={(e) => set("deposit")(digits(e.target.value))} placeholder="Rp 0" aria-label="Deposit" className={field} />
                </Section>
              </>
            )}
            <Section title="Penawaran"><Chips options={["Bisa nego", "Harga pas"]} value={form.nego} onChange={set("nego")} /></Section>
            <Section title="Titik temu COD*"><Chips options={pickups} value={form.pickup} onChange={set("pickup")} /></Section>
          </div>
          <div className={card}>
            <Section title="Deskripsi*">
              <textarea value={form.description} maxLength={2000} rows={7} onChange={(e) => set("description")(e.target.value)} placeholder="Ceritakan kondisi, kelengkapan, dsb." aria-label="Deskripsi" className={field} />
            </Section>
            <label className="mt-4 flex gap-2 text-sm">
              <input type="checkbox" checked={agree} onChange={(e) => { setAgree(e.target.checked); setError(""); }} />
              Saya tidak menjual barang terlarang (narkoba, miras, rokok/vape, senjata, obat resep, soal ujian/joki, barang curian/bajakan, konten dewasa).
            </label>
          </div>
        </div>
      )}
      <p role="alert" className="mt-2 min-h-4 text-xs font-semibold text-red-600">{error}</p>
      <div className="flex flex-wrap items-center justify-end gap-3 border-t border-white/70 pt-4 text-sm font-semibold">
        <p className="mr-auto font-normal">{leaving ? "Keluar tanpa memposting?" : step === 1 ? "Berikutnya: atur harga & titik COD" : "Langkah terakhir"}</p>
        {leaving ? (
          <>
            <button type="button" onClick={() => setLeaving(false)} className="glass-btn rounded-full px-6 py-3">Lanjut isi</button>
            <button type="button" onClick={onClose} className="rounded-full bg-red-600 px-6 py-3 text-white">Keluar</button>
          </>
        ) : (
          <>
            <button type="button" onClick={step === 1 ? close : () => { setStep(1); setError(""); }} className="glass-btn rounded-full px-7 py-3">{step === 1 ? "Batal" : "Kembali"}</button>
            <button type="button" onClick={step === 1 ? next : post} className="glass-btn glass-on rounded-full px-8 py-3">{step === 1 ? "Lanjut →" : "Posting Barang"}</button>
          </>
        )}
      </div>
    </Overlay>
  );
}
