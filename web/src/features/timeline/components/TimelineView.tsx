"use client";
import { usePathname, useRouter, useSearchParams } from "next/navigation";
import { useEffect, useRef, useState } from "react";
import { useStored } from "@/core/storage/useStored";
import { SortMenu } from "@/features/market/components/SortMenu";
import { AppShell } from "@/shared/layout/AppShell";
import { Overlay } from "@/shared/overlay/Overlay";
import { SearchBox } from "@/shared/search/SearchBox";
import { tags } from "../data/posts";
import { usePosts } from "../data/store";
import { score, tagColor, timeAgo, type Post } from "../domain/post";
import { CreatePostOverlay } from "./CreatePostOverlay";
import { DiscussionPanel } from "./DiscussionPanel";
import { emptyFilter, PostFilterOverlay, ranges, sorts, type PostFilter } from "./PostFilterOverlay";
import { PostCard } from "./PostCard";

// Pintasan tag di baris tab (bawaan lib: WTB, Kuesioner, Informasi; minimal 3)
const defaultShortcuts = ["WTB", "Kuesioner", "Informasi"];
const windowMin: Record<string, number> = { "24 jam terakhir": 1440, "Minggu ini": 10080, "Bulan ini": 43200 };
const hot = (p: Post) => score(p) / Math.pow(p.ageMin / 60 + 2, 1.5);
export const orderBy: Record<string, (a: Post, b: Post) => number> = {
  Terbaru: (a, b) => a.ageMin - b.ageMin,
  Terpopuler: (a, b) => hot(b) - hot(a),
  Teratas: (a, b) => score(b) - score(a),
  "Paling banyak komentar": (a, b) => b.comments - a.comments,
  "Segera berakhir": (a, b) => a.expiresMin - a.ageMin - (b.expiresMin - b.ageMin),
};

export function TimelineView() {
  const router = useRouter();
  const posts = usePosts();
  const segs = usePathname().split("/");
  const selected = segs[1] === "post" ? posts.find((p) => p.id === segs[2]) : undefined;
  const creating = useSearchParams().get("buat") === "1";
  const [filter, setFilter] = useState<PostFilter>(emptyFilter);
  const [filtering, setFiltering] = useState(false);
  const [editing, setEditing] = useState(false);
  const [shortcuts, saveShortcuts] = useStored("wts.post_shortcuts", defaultShortcuts);
  const [limit, setLimit] = useState(20);
  const [loading, setLoading] = useState(false);
  const sentinel = useRef<HTMLDivElement>(null);
  const [notice, setNotice] = useState("");
  const say = (t: string) => { setNotice(t); setTimeout(() => setNotice(""), 2500); };
  const go = (url: string) => window.history.pushState(null, "", url);

  const list = posts
    .filter((p) => p.expiresMin > p.ageMin)
    .filter((p) => filter.tag === "Semua" || p.tags.includes(filter.tag))
    .filter((p) => !windowMin[filter.range] || p.ageMin <= windowMin[filter.range])
    .filter((p) => !filter.photo || p.images.length > 0)
    .filter((p) => !filter.hideClosed || !p.closed)
    .sort(orderBy[filter.sort]);
  const pinned = list.filter((p) => p.official);
  const feed = [...pinned, ...list.filter((p) => !p.official)];
  const latest = [...posts].sort(orderBy.Terbaru).slice(0, 6);
  const active = filter.range !== emptyFilter.range || filter.photo || filter.hideClosed;
  const pick = (t: string) => { setFilter({ ...filter, tag: t }); setLimit(20); if (selected) go("/"); };

  // gulir ke bawah: skeleton tampil sebentar, lalu 20 postingan berikutnya masuk
  const more = !selected && feed.length > limit;
  useEffect(() => {
    const el = sentinel.current;
    if (!more || loading || !el) return;
    const io = new IntersectionObserver(([e]) => e.isIntersecting && setLoading(true), { rootMargin: "300px" });
    io.observe(el);
    return () => io.disconnect();
  }, [more, loading, limit]);
  useEffect(() => {
    if (!loading) return;
    const t = setTimeout(() => { setLimit((l) => l + 20); setLoading(false); }, 900);
    return () => clearTimeout(t);
  }, [loading]);

  const right = selected ? (
    <DiscussionPanel post={selected} />
  ) : (
    <aside className="glass hidden rounded-[20px] p-5 min-[1440px]:sticky min-[1440px]:top-20 min-[1440px]:block">
      <h2 className="text-[15px] font-bold">Postingan Terbaru</h2>
      <ul>
        {latest.map((p) => (
          <li key={p.id} className="border-b border-slate-200/70 py-3 last:border-0">
            <button onClick={() => go(`/post/${p.id}`)} className="w-full text-left">
              <span className={`rounded-full px-2.5 py-0.5 text-[11px] font-semibold ${tagColor(p.tags[0])}`}>{p.tags[0]}</span>
              <span className="mt-1 line-clamp-2 block text-[13px] font-bold leading-5">{p.title}</span>
              <span className="text-[11px] text-slate-500">{p.anonymous ? "Anonim" : p.author} · {timeAgo(p.ageMin)} · {p.comments} komentar</span>
            </button>
          </li>
        ))}
      </ul>
    </aside>
  );

  return (
    <AppShell title="Want to Share" fab="share" onFilter={() => setFiltering(true)} filterActive={active}
      searchBox={
        <SearchBox storageKey="wts.post_search_history" placeholder="Cari postingan, orang, market"
          suggest={(q) => [...new Set([...tags.filter((t) => t.toLowerCase().includes(q)), ...posts.filter((p) => p.title.toLowerCase().includes(q)).map((p) => p.title)])].slice(0, 6)}
          chips={{ title: "Cari berdasarkan kategori", items: tags, onPick: (t) => router.push(`/search?${new URLSearchParams({ tag: t, tab: "Postingan" })}`) }}
          onSubmit={(q) => router.push(`/search?${new URLSearchParams({ q })}`)} />
      }>
      <div className="px-4 py-4">
        <div className="mx-auto flex w-full max-w-[680px] flex-wrap items-center gap-2.5">
          {["Semua", ...shortcuts].map((c) => (
            <button key={c} onClick={() => pick(c)} aria-pressed={filter.tag === c} className={`glass-btn rounded-full px-4 py-1.5 text-sm font-semibold ${filter.tag === c ? "glass-on" : "text-slate-600"}`}>{c}</button>
          ))}
          <button onClick={() => setEditing(true)} aria-label="Edit pintasan" className="glass-btn rounded-full px-4 py-1.5 text-sm font-semibold">+</button>
          <SortMenu value={filter.sort} options={sorts} onChange={(s) => setFilter({ ...filter, sort: s })} />
        </div>

        <div className={`relative mx-auto mt-4 w-full max-w-[680px] transition-transform duration-300 ease-out ${selected ? "min-[1440px]:-translate-x-[60px]" : ""}`}>
          <section className="flex flex-col gap-4">
            {selected ? (
              <>
                <button onClick={() => go("/")} className="glass-btn self-start rounded-full px-4 py-1.5 text-sm font-semibold">‹ Kembali ke linimasa</button>
                <PostCard post={selected} detail notify={say} />
              </>
            ) : feed.length === 0 ? (
              <p className="glass rounded-3xl p-10 text-center text-sm text-slate-500">Belum ada postingan. Coba ubah filter.</p>
            ) : (
              <>
                {feed.slice(0, limit).map((p) => <PostCard key={p.id} post={p} onOpen={(id) => go(`/post/${id}`)} notify={say} />)}
                {loading && <><PostSkeleton /><PostSkeleton /></>}
                {feed.length > limit && <div ref={sentinel} aria-hidden className="h-1" />}
              </>
            )}
          </section>
          <div className={`mt-4 min-[1440px]:absolute min-[1440px]:inset-y-0 min-[1440px]:left-full min-[1440px]:ml-[22px] min-[1440px]:mt-0 ${selected ? "min-[1440px]:w-[400px]" : "min-[1440px]:w-[340px]"}`}>{right}</div>
        </div>
      </div>

      {creating && <CreatePostOverlay onClose={() => go("/")} onPosted={() => { go("/"); setFilter(emptyFilter); say("Postingan terbit."); }} />}
      {filtering && <PostFilterOverlay value={filter} onApply={(f) => { setFilter(f); setLimit(20); }} onClose={() => setFiltering(false)} />}
      {editing && (
        <Overlay title="Edit pintasan" onClose={() => setEditing(false)}>
          <p className="mt-2 text-sm text-slate-500">Pilih kategori yang tampil di baris tab. Minimal 3.</p>
          <div className="mt-4 flex flex-wrap gap-2">
            {tags.map((t) => {
              const on = shortcuts.includes(t);
              return <button key={t} aria-pressed={on} disabled={on && shortcuts.length <= 3} onClick={() => saveShortcuts(on ? shortcuts.filter((x) => x !== t) : [...shortcuts, t])} className={`glass-btn rounded-full px-4 py-2 text-sm font-semibold disabled:opacity-60 ${on ? "glass-on" : ""}`}>{on ? "✓ " : "+ "}{t}</button>;
            })}
          </div>
        </Overlay>
      )}
      {notice && <p role="status" className="glass fixed bottom-24 left-1/2 z-[60] -translate-x-1/2 rounded-full px-5 py-2.5 text-sm font-semibold">{notice}</p>}
    </AppShell>
  );
}
void ranges;

function PostSkeleton() {
  return (
    <div className="animate-pulse overflow-hidden rounded-[20px] bg-white p-4 shadow-[0_2px_14px_rgb(15_23_42/0.07)]" aria-hidden>
      <div className="flex items-center gap-3"><div className="size-10 rounded-full bg-slate-200" /><div className="flex-1 space-y-2"><div className="h-3 w-1/3 rounded bg-slate-200" /><div className="h-2.5 w-1/2 rounded bg-slate-100" /></div></div>
      <div className="mt-3 h-4 w-16 rounded-full bg-slate-200" />
      <div className="mt-3 h-5 w-4/5 rounded bg-slate-200" />
      <div className="mt-4 aspect-[680/300] rounded-3xl bg-slate-200" />
      <div className="mt-4 flex gap-5"><div className="h-5 w-24 rounded bg-slate-100" /><div className="h-5 w-10 rounded bg-slate-100" /></div>
    </div>
  );
}
