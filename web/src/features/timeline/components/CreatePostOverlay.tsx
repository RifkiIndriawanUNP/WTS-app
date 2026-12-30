"use client";
import { useState } from "react";
import { Avatar } from "@/shared/layout/Avatar";
import { Overlay } from "@/shared/overlay/Overlay";
import { useProfiles } from "@/features/profile/hooks/useProfiles";
import { tags } from "../data/posts";
import { addPost } from "../data/store";

const days = [1, 3, 7, 14, 30];
const box = "w-full rounded-xl bg-white/70 px-3 py-2.5 text-base";

export function CreatePostOverlay({ onClose, onPosted }: { onClose: () => void; onPosted: () => void }) {
  const { me } = useProfiles();
  const [title, setTitle] = useState("");
  const [content, setContent] = useState("");
  const [anon, setAnon] = useState(false);
  const [picked, setPicked] = useState<string[]>([]);
  const [days_, setDays] = useState(30);
  const [images, setImages] = useState<string[]>([]);
  const [link, setLink] = useState("");
  const [error, setError] = useState("");
  const [leaving, setLeaving] = useState(false);
  const dirty = title || content || images.length > 0 || picked.length > 0;
  const questionnaire = picked.includes("Kuesioner");

  const addImages = (files: FileList | null) => {
    const list = [...(files ?? [])];
    const ok = list.filter((f) => /^image\/(jpeg|png|webp)$/.test(f.type) && f.size <= 5 * 1024 * 1024);
    setError(ok.length < list.length ? "Hanya gambar JPG, PNG, atau WebP (tanpa GIF/video) maksimal 5 MB." : "");
    setImages((l) => [...l, ...ok.map((f) => URL.createObjectURL(f))].slice(0, 5));
  };
  const toggleTag = (t: string) => { setError(""); setPicked((p) => (p.includes(t) ? p.filter((x) => x !== t) : p.length >= 2 ? p : [...p, t])); };

  const post = () => {
    if (picked.length === 0) return setError("Pilih minimal 1 kategori.");
    if (!title.trim() && !content.trim()) return setError("Tulis sesuatu dulu.");
    if (title.length > 120) return setError("Judul maksimal 120 karakter.");
    if (title.length + content.length > 2000) return setError("Judul + isi maksimal 2000 karakter.");
    if (questionnaire && !/^https?:\/\//.test(link)) return setError("Tautan kuesioner wajib diawali http:// atau https://");
    addPost({
      id: `n${Date.now()}`, author: me.username, anonymous: anon, official: false, title: title.trim() || content.trim().slice(0, 80), content: title.trim() ? content.trim() : "",
      tags: picked, images, ageMin: 0, expiresMin: days_ * 1440, up: 0, down: 0, comments: 0, closed: false, edited: false, link: questionnaire ? link : null,
    });
    onPosted();
  };

  return (
    <Overlay title="Buat Postingan" wide onClose={() => (dirty ? setLeaving(true) : onClose())}>
      <div className="grid gap-x-6 md:grid-cols-[2fr_3fr]">
        <div>
          <div className="mt-4 flex items-center gap-3">
            <Avatar name={anon ? "?" : me.name} src={anon ? undefined : me.avatar} size={48} />
            <p className="mr-auto text-sm"><b className="block">{anon ? "Anonim" : me.name}</b>{!anon && `${me.major} ’${me.year}`}</p>
            <label className="flex items-center gap-2 text-xs font-semibold">
              <input type="checkbox" role="switch" checked={anon} onChange={(e) => setAnon(e.target.checked)} className="size-4" />Anonymous
            </label>
          </div>
          <p className="mb-2 mt-4 text-base font-bold">Kategori<span className="text-red-600">*</span> <span className="text-sm font-normal">(1–2)</span></p>
          <div className="flex flex-wrap gap-2">
            {tags.map((t) => <button type="button" key={t} aria-pressed={picked.includes(t)} onClick={() => toggleTag(t)} className={`glass-btn rounded-full px-4 py-2 text-sm font-semibold ${picked.includes(t) ? "glass-on" : ""}`}>{t}</button>)}
          </div>
          <p className="mb-2 mt-4 text-base font-bold">Hilang otomatis setelah</p>
          <div className="flex flex-wrap gap-2">
            {days.map((d) => <button type="button" key={d} aria-pressed={days_ === d} onClick={() => setDays(d)} className={`glass-btn rounded-full px-4 py-2 text-sm font-semibold ${days_ === d ? "glass-on" : ""}`}>{d} hari</button>)}
          </div>
        </div>
        <div>
          <div className="glass-card mt-4" onDragOver={(e) => e.preventDefault()} onDrop={(e) => { e.preventDefault(); addImages(e.dataTransfer.files); }}>
            <input value={title} maxLength={120} onChange={(e) => setTitle(e.target.value)} placeholder="Judul (opsional)" aria-label="Judul" className="w-full border-b border-white/80 bg-transparent pb-2 text-xl font-bold outline-none" />
            <textarea value={content} rows={5} maxLength={2000} onChange={(e) => { setContent(e.target.value); setError(""); }} placeholder="Tulis isi postingan..." aria-label="Isi postingan" className="mt-3 w-full resize-none bg-transparent text-base outline-none" />
            <div className="flex flex-wrap gap-3">
              {images.map((src, i) => (
                <div key={src} className="relative size-16">
                  <img src={src} alt={`Gambar ${i + 1}`} className="size-full rounded-xl object-cover" />
                  <button type="button" aria-label={`Hapus gambar ${i + 1}`} onClick={() => setImages(images.filter((x) => x !== src))} className="absolute -right-2 -top-2 size-6 rounded-full bg-slate-800 text-xs text-white">✕</button>
                </div>
              ))}
              {images.length < 5 && (
                <label className="grid size-16 cursor-pointer place-items-center rounded-xl border-2 border-dashed border-white text-2xl focus-within:border-blue-600">+
                  <input type="file" accept="image/jpeg,image/png,image/webp" multiple className="sr-only" onChange={(e) => { addImages(e.target.files); e.target.value = ""; }} />
                </label>
              )}
            </div>
            <p className="mt-2 text-xs text-slate-500">{images.length}/5 gambar · bisa diseret ke kotak</p>
          </div>
          {questionnaire && <input value={link} onChange={(e) => setLink(e.target.value)} placeholder="Tautan kuesioner (https://...)" aria-label="Tautan kuesioner" className={`${box} mt-3`} />}
        </div>
      </div>
      <p role="alert" className="mt-2 min-h-4 text-xs font-semibold text-red-600">{error}</p>
      <div className="flex flex-wrap items-center justify-end gap-3 border-t border-white/70 pt-4 text-sm font-semibold">
        {leaving ? (
          <>
            <p className="mr-auto">Keluar tanpa memposting?</p>
            <button type="button" onClick={() => setLeaving(false)} className="glass-btn rounded-full px-6 py-3">Lanjut isi</button>
            <button type="button" onClick={onClose} className="rounded-full bg-red-600 px-6 py-3 text-white">Keluar</button>
          </>
        ) : <button type="button" onClick={post} className="glass-btn glass-on rounded-full px-10 py-3">Posting</button>}
      </div>
    </Overlay>
  );
}
