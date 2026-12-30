"use client";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { Avatar } from "@/shared/layout/Avatar";
import { Overlay } from "@/shared/overlay/Overlay";
import { useProfiles } from "@/features/profile/hooks/useProfiles";
import { removePost, useSaved, useVotes } from "../data/store";
import { score, tagColor, timeAgo, type Post } from "../domain/post";
import { ImageCarousel } from "./ImageCarousel";

type Props = { post: Post; variant?: "card" | "row"; expandable?: boolean; detail?: boolean; query?: string; onOpen?: (id: string) => void; notify?: (t: string) => void };

export function PostCard({ post: p, variant = "card", expandable = false, detail = false, onOpen, notify }: Props) {
  const router = useRouter();
  const { byId, byUsername, hrefOf, me } = useProfiles();
  const { isSaved, toggle } = useSaved();
  const { votes, vote } = useVotes();
  const [menu, setMenu] = useState(false);
  const [confirm, setConfirm] = useState(false);
  const [more, setMore] = useState(false);
  const author = byUsername(p.author);
  const mineOwn = author?.id === me.id;
  const href = p.anonymous ? null : hrefOf(author);
  const open = () => (onOpen ? onOpen(p.id) : router.push(`/post/${p.id}`));
  const tagLink = (t: string) => router.push(`/search?${new URLSearchParams({ tag: t, tab: "Postingan" })}`);
  const say = (t: string) => { setMenu(false); notify?.(t); };
  const left = p.expiresMin - p.ageMin;
  void byId;

  if (variant === "row" && expandable)
    return (
      <div className="border-b border-slate-200/70 px-5 py-4 last:border-0">
        <span className="flex flex-wrap items-center gap-2 text-xs">
          {p.tags.map((t) => <button key={t} onClick={() => tagLink(t)} className={`rounded-full px-3 py-0.5 font-semibold ${tagColor(t)}`}>{t}</button>)}
          {p.anonymous && mineOwn && <span className="text-slate-500">Anonim, hanya kamu yang tahu</span>}
        </span>
        <button onClick={() => setMore(!more)} aria-expanded={more} className="mt-2 block w-full text-left">
          <span className="block text-base font-bold leading-6">{p.title}</span>
          {p.content && !more && <span className="text-sm font-semibold text-blue-600">...more</span>}
        </button>
        {more && p.content && (
          <div className="mt-1">
            <p className="whitespace-pre-line text-sm leading-6 text-slate-600">{p.content}</p>
            <span className="mt-2 flex gap-4 text-sm font-semibold text-blue-600">
              <button onClick={() => setMore(false)}>Lebih sedikit</button>
              <button onClick={open}>Buka postingan ›</button>
            </span>
          </div>
        )}
        <span className="mt-1 flex gap-4 text-sm text-slate-500"><span>{timeAgo(p.ageMin)}</span><span>↑ {score(p, votes[p.id] ?? 0)}</span><span>▢ {p.comments}</span></span>
      </div>
    );

  if (variant === "row")
    return (
      <div className="relative border-b border-slate-200/70 last:border-0">
        <button onClick={open} className="block w-full px-5 py-4 text-left">
          <span className="flex flex-wrap items-center gap-2 text-xs">
            {p.tags.map((t) => <span key={t} className={`rounded-full px-3 py-0.5 font-semibold ${tagColor(t)}`}>{t}</span>)}
            {p.anonymous && mineOwn && <span className="text-slate-500">Anonim, hanya kamu yang tahu</span>}
          </span>
          <span className="mt-2 block text-base font-bold leading-6">{p.title}</span>
          <span className="mt-1 flex gap-4 text-sm text-slate-500"><span>{timeAgo(p.ageMin)}</span><span>↑ {score(p, votes[p.id] ?? 0)}</span><span>▢ {p.comments}</span></span>
        </button>
      </div>
    );

  const who = p.anonymous ? "Anonim" : author?.name ?? p.author;
  const info = (
    <>
      <Avatar name={p.anonymous ? "?" : who} src={p.anonymous ? undefined : author?.avatar} size={40} />
      <span>
        <b className="block text-sm leading-5">{who}</b>
        <span className="text-xs text-slate-500">{p.anonymous || !author?.major ? "" : `${author.major} ’${author.year} · `}{timeAgo(p.ageMin)}{p.edited ? " · Diedit" : ""}</span>
      </span>
    </>
  );
  const my = votes[p.id] ?? 0;
  const saved = isSaved(p.id);
  const ico = (d: string, fill = false) => <svg viewBox="0 0 24 24" className="size-5" fill={fill ? "currentColor" : "none"} stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" aria-hidden><path d={d} /></svg>;

  return (
    <article className="no-lift overflow-hidden rounded-[20px] bg-white shadow-[0_2px_14px_rgb(15_23_42/0.07)]">
      <div className="px-4 pt-4">
        <div className="flex items-center gap-3">
          {href ? <Link href={href} className="flex items-center gap-3">{info}</Link> : <div className="flex items-center gap-3">{info}</div>}
          <div className="relative ml-auto">
            <button onClick={() => setMenu(!menu)} aria-label="Menu postingan" aria-expanded={menu} className="grid size-7 place-items-center rounded-full text-xs tracking-widest text-slate-500 hover:bg-slate-100">•••</button>
            {menu && (
              <div className="glass-menu absolute right-0 top-full z-20 mt-2 w-48 rounded-2xl p-2">
                {[
                  ["Bagikan", () => { navigator.clipboard?.writeText(`${location.origin}/post/${p.id}`); say("Tautan postingan disalin."); }],
                  [saved ? "Batal simpan" : "Simpan", () => { toggle(p.id); setMenu(false); }],
                  ["Laporkan", () => say("Fitur laporan belum tersedia.")],
                  ...(mineOwn ? ([["Hapus postingan", () => { setMenu(false); setConfirm(true); }]] as [string, () => void][]) : []),
                ].map(([label, run]) => <button key={label as string} onClick={run as () => void} className="block w-full rounded-lg px-3 py-2 text-left text-sm hover:bg-white">{label as string}</button>)}
              </div>
            )}
          </div>
        </div>

        <div className="mt-3 flex flex-wrap items-center gap-2">
          {p.official && <span className="rounded-full bg-amber-100 px-3 py-1 text-xs font-bold text-amber-700">Resmi</span>}
          {p.tags.map((t) => <button key={t} onClick={() => tagLink(t)} className={`rounded-full px-3 py-0.5 text-xs font-semibold ${tagColor(t)}`}>{t}</button>)}
          {p.closed && <span className="rounded-full bg-slate-200 px-3 py-1 text-xs font-bold">Selesai</span>}
        </div>

        <button onClick={detail ? undefined : open} className="mt-3 block w-full pb-4 text-left">
          <h2 className="text-xl font-bold leading-[30px]">{p.title}</h2>
          {p.content && <p className={`mt-1 text-sm leading-6 text-slate-600 ${detail ? "" : "line-clamp-3"}`}>{p.content}</p>}
        </button>

        {p.link && (
          <div className="mb-4 rounded-2xl bg-slate-50 p-4">
            <p className="text-sm font-bold">Kuesioner</p>
            <p className="text-sm text-slate-500">Dibuka di tab baru setelah konfirmasi.</p>
            <a href={p.link} target="_blank" rel="noopener noreferrer nofollow ugc" onClick={(e) => { if (!confirm2(p.link!)) e.preventDefault(); }} className="mt-2 inline-block rounded-full bg-blue-600 px-5 py-2 text-sm font-semibold text-white">Isi Kuesioner</a>
          </div>
        )}
      </div>

      {p.images.length > 0 && <ImageCarousel images={p.images} className="aspect-[680/440]" />}

      <div className="flex items-center gap-5 px-5 py-3 text-slate-900">
        <span className="flex items-center gap-1">
          <button onClick={() => vote(p.id, 1)} aria-pressed={my === 1} aria-label="Upvote" className={`rounded-full p-1 ${my === 1 ? "text-blue-600" : ""}`}>{ico("M12 20V5M5 12l7-7 7 7")}</button>
          <b className="min-w-5 text-center text-sm">{score(p, my)}</b>
          <button onClick={() => vote(p.id, -1)} aria-pressed={my === -1} aria-label="Downvote" className={`rounded-full p-1 ${my === -1 ? "text-red-600" : ""}`}>{ico("M12 4v15M5 12l7 7 7-7")}</button>
        </span>
        <button onClick={open} aria-label="Komentar" className="flex items-center gap-1.5 text-sm font-semibold">{ico("M21 11.5a8.5 8.5 0 01-12.5 7.5L3 21l2-5.5A8.5 8.5 0 1121 11.5z")}{p.comments}</button>
        <button onClick={() => toggle(p.id)} aria-pressed={saved} aria-label={saved ? "Batal simpan" : "Simpan"} className={`ml-auto rounded-full p-1 ${saved ? "text-blue-600" : ""}`}>{ico("M6 3h12v18l-6-4-6 4z", saved)}</button>
      </div>

      {confirm && (
        <Overlay title="Hapus postingan?" onClose={() => setConfirm(false)}>
          <p className="mt-4 text-base">Postingan akan dihapus dari linimasa.</p>
          <div className="mt-5 flex justify-end gap-2 text-sm font-semibold">
            <button onClick={() => setConfirm(false)} className="glass-btn rounded-full px-6 py-3">Batal</button>
            <button onClick={() => { removePost(p.id); setConfirm(false); if (detail) router.push("/"); }} className="rounded-full bg-red-600 px-6 py-3 text-white">Hapus</button>
          </div>
        </Overlay>
      )}
    </article>
  );
}

const confirm2 = (url: string) => window.confirm(`Anda akan membuka tautan eksternal:\n${url}`);
