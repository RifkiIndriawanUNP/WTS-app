"use client";
import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { useState } from "react";
import { ProductCard, ProductDetail, useFavorites, useProducts } from "@/features/market";
import { useProfiles } from "@/features/profile/hooks/useProfiles";
import { PostCard } from "@/features/timeline/components/PostCard";
import { tags } from "@/features/timeline/data/posts";
import { usePosts } from "@/features/timeline/data/store";
import { orderBy } from "@/features/timeline/components/TimelineView";
import { Avatar } from "@/shared/layout/Avatar";
import { AppShell } from "@/shared/layout/AppShell";
import { Overlay } from "@/shared/overlay/Overlay";
import { SearchBox } from "@/shared/search/SearchBox";

const tabs = ["Semua", "Orang", "Postingan", "Market"];

export function SearchPage() {
  const router = useRouter();
  const params = useSearchParams();
  const q = params.get("q") ?? "";
  const tag = params.get("tag") ?? "";
  const photo = params.get("foto") === "1";
  const open = params.get("aktif") === "1";
  const tab = tabs.includes(params.get("tab") ?? "") ? params.get("tab")! : "Semua";
  const posts = usePosts();
  const products = useProducts();
  const { all, hrefOf } = useProfiles();
  const { favorites, toggle } = useFavorites();
  const [filtering, setFiltering] = useState(false);
  const [selected, setSelected] = useState<string | null>(null);
  const [notice, setNotice] = useState("");
  const say = (t: string) => { setNotice(t); setTimeout(() => setNotice(""), 2500); };

  const go = (next: Record<string, string | boolean>) => {
    const sp = new URLSearchParams();
    Object.entries({ q, tag, tab, ...next }).forEach(([k, v]) => v && v !== true && sp.set(k, String(v)));
    for (const [k, v] of Object.entries({ foto: photo, aktif: open, ...next })) if (v === true && (k === "foto" || k === "aktif")) sp.set(k, "1");
    window.history.pushState(null, "", `/search?${sp}`);
  };

  const k = q.toLowerCase();
  const filtered = posts.filter((p) => p.expiresMin > p.ageMin)
    .filter((p) => !k || p.title.toLowerCase().includes(k) || p.content.toLowerCase().includes(k) || (!p.anonymous && p.author.includes(k)))
    .filter((p) => !tag || p.tags.includes(tag)).filter((p) => !photo || p.images.length > 0).filter((p) => !open || !p.closed).sort(orderBy.Terpopuler);
  const people = k ? all.filter((p) => p.name.toLowerCase().includes(k) || p.username.includes(k)) : [];
  const items = k ? products.filter((p) => p.title.toLowerCase().includes(k)) : [];
  const hasQuery = k.length >= 2 || !!tag || photo || open;
  const chips: [string, () => void][] = [
    ...(tag ? [[tag, () => go({ tag: "" })] as [string, () => void]] : []),
    ...(photo ? [["Berfoto", () => go({ foto: false })] as [string, () => void]] : []),
    ...(open ? [["Tanpa yang selesai", () => go({ aktif: false })] as [string, () => void]] : []),
  ];
  const sel = products.find((p) => p.id === selected);
  const postList = (n: number) => <div className="overflow-hidden rounded-2xl bg-white/70">{filtered.slice(0, n).map((p) => <PostCard key={p.id} post={p} variant="row" expandable />)}</div>;
  const heading = (t: string, to: string) => (
    <div className="mb-3 mt-6 flex items-center justify-between"><h2 className="text-lg font-bold">{t}</h2><button onClick={() => go({ tab: to })} className="text-sm font-semibold text-blue-600">Lihat semua</button></div>
  );
  const personRow = (p: (typeof people)[number]) => (
    <Link key={p.id} href={hrefOf(p)!} className="glass flex items-center gap-3 rounded-2xl p-3">
      <Avatar name={p.name} src={p.avatar} size={44} />
      <span><b className="block">{p.name}</b><span className="text-sm text-slate-500">@{p.username}{p.major && ` · ${p.major} ’${p.year}`}</span></span>
    </Link>
  );
  const grid = (list: typeof items) => (
    <div className="grid grid-cols-2 gap-3 md:grid-cols-3 lg:grid-cols-4">
      {list.map((p) => <ProductCard key={p.id} product={p} query={q} liked={favorites.includes(p.id)} onLike={() => toggle(p.id)} onOpen={() => setSelected(p.id)} />)}
    </div>
  );
  const empty = (t: string) => <p className="glass rounded-3xl p-10 text-center text-sm text-slate-500">Tidak ada hasil untuk {t}. Coba kata kunci lain atau hapus sebagian filter.</p>;

  return (
    <AppShell title="Wts." onFilter={() => setFiltering(true)} filterActive={chips.length > 0}
      searchBox={
        <SearchBox key={q} query={q} storageKey="wts.post_search_history" placeholder="Cari postingan, orang, market"
          suggest={(s) => [...new Set([...tags.filter((t) => t.toLowerCase().includes(s)), ...posts.filter((p) => p.title.toLowerCase().includes(s)).map((p) => p.title)])].slice(0, 6)}
          chips={{ title: "Cari berdasarkan kategori", items: tags, onPick: (t) => go({ tag: t, tab: "Postingan" }) }}
          onSubmit={(s) => go({ q: s })} />
      }>
      <div className="mx-auto max-w-[900px] px-4 py-4">
        <div className="flex items-center gap-2">
          <button onClick={() => router.push("/")} aria-label="Kembali ke Home" className="glass-btn size-11 shrink-0 rounded-full text-xl">‹</button>
          <div className="glass grid flex-1 grid-cols-4 gap-1 rounded-full p-1.5">
            {tabs.map((t) => <button key={t} onClick={() => go({ tab: t })} aria-pressed={tab === t} className={`glass-btn rounded-full py-2 text-sm font-bold ${tab === t ? "glass-on" : ""}`}>{t}</button>)}
          </div>
        </div>
        {chips.length > 0 && (
          <div className="mt-3 flex flex-wrap items-center gap-2">
            {chips.map(([label, rm]) => <button key={label} aria-label={`Hapus filter ${label}`} onClick={rm} className="glass-btn rounded-full px-3 py-1.5 text-sm font-semibold">{label} ✕</button>)}
            <button onClick={() => go({ tag: "", foto: false, aktif: false })} className="text-sm font-bold text-blue-600">Hapus semua</button>
          </div>
        )}

        <div className="mt-4">
          {!hasQuery ? (
            <p className="glass rounded-3xl p-10 text-center text-sm text-slate-500">Ketik untuk mencari postingan, orang, atau market (minimal 2 huruf), atau pilih kategori di kolom cari.</p>
          ) : tab === "Orang" ? (
            people.length ? <div className="flex flex-col gap-3">{people.map(personRow)}</div> : empty(`"${q}"`)
          ) : tab === "Postingan" ? (
            filtered.length ? <div className="flex flex-col gap-4">{postList(30)}</div> : empty(q ? `"${q}"` : `kategori ${tag}`)
          ) : tab === "Market" ? (
            items.length ? grid(items) : empty(`"${q}"`)
          ) : (
            <>
              {people.length > 0 && <>{heading("Orang", "Orang")}<div className="flex flex-col gap-3">{people.slice(0, 3).map(personRow)}</div></>}
              {filtered.length > 0 && <>{heading("Postingan", "Postingan")}<div className="flex flex-col gap-4">{postList(3)}</div></>}
              {items.length > 0 && <>{heading("Market", "Market")}{grid(items.slice(0, 4))}</>}
              {!people.length && !filtered.length && !items.length && empty(q ? `"${q}"` : "filter ini")}
            </>
          )}
        </div>
      </div>
      {filtering && (
        <Overlay title="Filter pencarian" onClose={() => setFiltering(false)}>
          <p className="mb-2 mt-4 text-base font-bold">Kategori</p>
          <div className="flex flex-wrap gap-2">{tags.map((t) => <button key={t} aria-pressed={tag === t} onClick={() => go({ tag: tag === t ? "" : t })} className={`glass-btn rounded-full px-4 py-2 text-sm font-semibold ${tag === t ? "glass-on" : ""}`}>{t}</button>)}</div>
          <div className="mt-4 flex gap-2">
            <button aria-pressed={photo} onClick={() => go({ foto: !photo })} className={`glass-btn rounded-full px-4 py-2 text-sm font-semibold ${photo ? "glass-on" : ""}`}>Berfoto</button>
            <button aria-pressed={open} onClick={() => go({ aktif: !open })} className={`glass-btn rounded-full px-4 py-2 text-sm font-semibold ${open ? "glass-on" : ""}`}>Tanpa yang selesai</button>
          </div>
          <div className="mt-5 flex justify-end border-t border-white/70 pt-4"><button onClick={() => setFiltering(false)} className="glass-btn glass-on rounded-full px-8 py-3 text-sm font-semibold">Selesai</button></div>
        </Overlay>
      )}
      {sel && <ProductDetail key={sel.id} product={sel} liked={favorites.includes(sel.id)} onLike={() => toggle(sel.id)} onClose={() => setSelected(null)} />}
      {notice && <p role="status" className="glass fixed bottom-24 left-1/2 z-[60] -translate-x-1/2 rounded-full px-5 py-2.5 text-sm font-semibold">{notice}</p>}
    </AppShell>
  );
}
