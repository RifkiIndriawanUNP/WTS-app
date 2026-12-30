"use client";
import { useState } from "react";
import { Avatar } from "@/shared/layout/Avatar";
import { Overlay } from "@/shared/overlay/Overlay";
import { prodiList, type Profile } from "../domain/profile";

const box = "w-full rounded-xl bg-white/70 px-3 py-2.5 text-base";

// perkecil foto ke 256 px agar muat di penyimpanan browser
const shrink = (file: File) =>
  new Promise<string>((resolve, reject) => {
    const img = new Image();
    img.onload = () => {
      const s = Math.min(1, 256 / Math.min(img.width, img.height));
      const c = document.createElement("canvas");
      c.width = Math.round(img.width * s); c.height = Math.round(img.height * s);
      c.getContext("2d")!.drawImage(img, 0, 0, c.width, c.height);
      resolve(c.toDataURL("image/webp", 0.8));
    };
    img.onerror = reject;
    img.src = URL.createObjectURL(file);
  });

export function EditProfileOverlay({ profile, taken, onSave, onClose }: { profile: Profile; taken: string[]; onSave: (p: Profile) => void; onClose: () => void }) {
  const [d, setD] = useState(profile);
  const [error, setError] = useState("");
  const set = (k: keyof Profile) => (v: string) => { setD((x) => ({ ...x, [k]: v })); setError(""); };

  const pick = async (f: File | undefined) => {
    if (!f) return;
    if (!/^image\/(jpeg|png|webp)$/.test(f.type) || f.size > 5 * 1024 * 1024) return setError("Foto harus JPG, PNG, atau WebP maksimal 5 MB.");
    try { const url = await shrink(f); setD((x) => ({ ...x, avatar: url })); } catch { setError("Foto tidak bisa dibaca."); }
  };
  const save = () => {
    if (!d.name.trim()) return setError("Nama wajib diisi.");
    if (d.name.length > 40) return setError("Nama maksimal 40 karakter.");
    if (!/^[a-z0-9_]{3,20}$/.test(d.username)) return setError("Username 3–20 karakter: huruf kecil, angka, atau _.");
    if (taken.includes(d.username)) return setError("Username sudah dipakai.");
    if (!/^\d{2}$/.test(d.year)) return setError("Angkatan berupa 2 angka, mis. 22.");
    onSave({ ...d, name: d.name.trim(), bio: d.bio.trim() });
    onClose();
  };

  return (
    <Overlay title="Edit Profil" wide onClose={onClose}>
      <div className="grid gap-x-6 md:grid-cols-[1fr_2fr]">
        <div className="mt-4 flex flex-col items-center gap-3">
          <Avatar name={d.name || "?"} src={d.avatar} size={112} />
          <label className="glass-btn cursor-pointer rounded-full px-5 py-2 text-sm font-semibold">Ganti foto
            <input type="file" accept="image/jpeg,image/png,image/webp" className="sr-only" onChange={(e) => { pick(e.target.files?.[0]); e.target.value = ""; }} />
          </label>
          {d.avatar && <button onClick={() => setD({ ...d, avatar: "" })} className="text-sm font-semibold text-red-600">Hapus foto</button>}
        </div>
        <div>
          <label className="mt-4 block text-sm font-bold">Nama tampilan<input value={d.name} maxLength={40} onChange={(e) => set("name")(e.target.value)} className={`${box} mt-1`} /></label>
          <label className="mt-3 block text-sm font-bold">Username<input value={d.username} maxLength={20} onChange={(e) => set("username")(e.target.value.toLowerCase())} className={`${box} mt-1`} /></label>
          <div className="mt-3 grid grid-cols-[2fr_1fr] gap-3">
            <label className="block text-sm font-bold">Program studi
              <select value={d.major} onChange={(e) => set("major")(e.target.value)} className={`${box} mt-1`}>{prodiList.map((p) => <option key={p}>{p}</option>)}</select>
            </label>
            <label className="block text-sm font-bold">Angkatan<input value={d.year} inputMode="numeric" maxLength={2} onChange={(e) => set("year")(e.target.value.replace(/\D/g, ""))} className={`${box} mt-1`} /></label>
          </div>
          <label className="mt-3 block text-sm font-bold">Bio <span className="font-normal">({d.bio.length}/160)</span>
            <textarea value={d.bio} rows={3} maxLength={160} onChange={(e) => set("bio")(e.target.value)} className={`${box} mt-1`} />
          </label>
        </div>
      </div>
      <p role="alert" className="mt-2 min-h-4 text-xs font-semibold text-red-600">{error}</p>
      <div className="flex justify-end gap-3 border-t border-white/70 pt-4 text-sm font-semibold">
        <button onClick={onClose} className="glass-btn rounded-full px-7 py-3">Batal</button>
        <button onClick={save} className="glass-btn glass-on rounded-full px-8 py-3">Simpan</button>
      </div>
    </Overlay>
  );
}
