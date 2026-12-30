"use client";
import Link from "next/link";
import { useState } from "react";
import { Avatar } from "@/shared/layout/Avatar";
import { useProfiles } from "@/features/profile/hooks/useProfiles";
import { seedComments } from "../data/comments";
import { useUserComments, useVotes } from "../data/store";
import { timeAgo, type Post } from "../domain/post";

type C = { id: string; author: string; body: string; parent: string | null; age: number; score: number; deleted: boolean; mine: boolean };
const sorts = ["Terbaik", "Terbaru", "Terlama"];

export function DiscussionPanel({ post }: { post: Post }) {
  const { byUsername, hrefOf, me } = useProfiles();
  const { list, add } = useUserComments();
  const { votes, vote } = useVotes("wts.cvotes");
  const [sort, setSort] = useState("Terbaik");
  const [text, setText] = useState("");
  const [replyTo, setReplyTo] = useState<C | null>(null);
  const [more, setMore] = useState<string[]>([]);
  const [error, setError] = useState("");

  const all: C[] = [
    ...seedComments.filter((c) => c.post === post.id).map((c) => ({ id: c.id, author: c.author, body: c.body, parent: c.parent, age: Math.max(1, post.ageMin - c.minutes), score: c.up - c.down, deleted: c.deleted, mine: false })),
    ...list.filter((c) => c.post === post.id).map((c) => ({ id: c.id, author: me.username, body: c.body, parent: c.parent, age: Math.max(0, (Date.now() - c.at) / 60000), score: 0, deleted: false, mine: true })),
  ];
  const sc = (c: C) => c.score + (votes[c.id] ?? 0);
  const order = (a: C, b: C) => (sort === "Terbaik" ? sc(b) - sc(a) : sort === "Terbaru" ? a.age - b.age : b.age - a.age);
  const kids = (id: string | null) => all.filter((c) => c.parent === id).sort(order);
  const depthOf = (c: C): number => (c.parent ? 1 + depthOf(all.find((x) => x.id === c.parent) ?? { ...c, parent: null }) : 0);

  const send = () => {
    const body = text.trim();
    if (!body) return;
    if (body.length > 1000) return setError("Komentar maksimal 1000 karakter.");
    if (post.closed) return setError("Postingan sudah selesai, komentar ditutup.");
    add(post.id, body, replyTo?.id ?? null);
    setText(""); setReplyTo(null); setError("");
  };

  const node = (c: C, depth: number) => {
    const p = byUsername(c.author);
    const name = c.author === post.author && post.anonymous ? "Penulis (Anonim)" : p?.name ?? c.author;
    const sub = kids(c.id);
    const shown = more.includes(c.id) ? sub : sub.slice(0, 1);
    const href = c.author === post.author && post.anonymous ? null : hrefOf(p);
    const head = <><Avatar name={name} src={p?.avatar} size={28} /><b className="text-[13px]">{name}</b></>;
    return (
      <li key={c.id} className="mt-4">
        <div className="flex items-center gap-2">
          {href ? <Link href={href} className="flex items-center gap-2">{head}</Link> : head}
          {c.author === post.author && !post.anonymous && <span className="rounded-full bg-blue-100 px-2 text-[11px] font-bold text-blue-700">Penulis</span>}
          <span className="text-xs text-slate-500">{timeAgo(c.age).replace(" lalu", "")}</span>
        </div>
        {c.deleted ? <p className="mt-1 pl-9 text-[13px] italic text-slate-500">[komentar dihapus]</p> : <p className="mt-1 break-words pl-9 text-[13px] leading-5">{c.body}</p>}
        {!c.deleted && (
          <div className="mt-1 flex items-center gap-1 pl-9 text-sm">
            <button onClick={() => vote(c.id, 1)} aria-pressed={votes[c.id] === 1} aria-label="Upvote komentar" className={`px-1.5 ${votes[c.id] === 1 ? "text-blue-600" : ""}`}>↑</button>
            <b>{sc(c)}</b>
            <button onClick={() => vote(c.id, -1)} aria-pressed={votes[c.id] === -1} aria-label="Downvote komentar" className={`px-1.5 ${votes[c.id] === -1 ? "text-red-600" : ""}`}>↓</button>
            {depth < 2 && <button onClick={() => setReplyTo(c)} className="ml-2 font-semibold text-slate-600">Balas</button>}
          </div>
        )}
        {shown.length > 0 && <ul className="ml-4 border-l border-dashed border-slate-300 pl-4">{shown.map((k) => node(k, depth + 1))}</ul>}
        {sub.length > shown.length && <button onClick={() => setMore([...more, c.id])} className="ml-10 mt-2 text-sm font-semibold text-blue-600">+ Lihat {sub.length - shown.length} balasan lainnya</button>}
      </li>
    );
  };
  void depthOf;

  return (
    <aside className="glass flex max-h-[calc(100dvh-7rem)] w-full flex-col rounded-3xl p-5 ">
      <div className="flex items-center justify-between">
        <h2 className="text-[15px] font-bold">Discussion {all.length}</h2>
        <select value={sort} onChange={(e) => setSort(e.target.value)} aria-label="Urutkan komentar" className="glass-btn rounded-lg px-2 py-1 text-xs font-semibold">{sorts.map((s) => <option key={s}>{s}</option>)}</select>
      </div>
      <ul className="min-h-24 flex-1 overflow-y-auto pr-1">
        {kids(null).length === 0 ? <p className="py-8 text-center text-sm text-slate-500">Belum ada komentar. Jadilah yang pertama.</p> : kids(null).map((c) => node(c, 0))}
      </ul>
      {replyTo && <p className="mt-2 flex justify-between text-xs">Membalas {byUsername(replyTo.author)?.name ?? replyTo.author}<button onClick={() => setReplyTo(null)} aria-label="Batal membalas">✕</button></p>}
      <p role="alert" className="min-h-4 text-xs font-semibold text-red-600">{error}</p>
      <form onSubmit={(e) => { e.preventDefault(); send(); }} className="flex items-center gap-2">
        <Avatar name={me.name} src={me.avatar} size={36} />
        <input value={text} onChange={(e) => { setText(e.target.value); setError(""); }} placeholder="Tambah komentar..." aria-label="Tambah komentar" className="min-w-0 flex-1 rounded-full bg-white/80 px-4 py-2 text-base" />
        <button disabled={!text.trim()} aria-label="Kirim komentar" className="size-10 shrink-0 rounded-full bg-blue-600 text-white disabled:opacity-40">➤</button>
      </form>
    </aside>
  );
}
