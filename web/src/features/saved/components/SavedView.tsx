"use client";
import { useState } from "react";
import { ProductCard, ProductDetail, useFavorites, useProducts, type Product } from "@/features/market";
import { PostCard } from "@/features/timeline/components/PostCard";
import { usePosts, useSaved } from "@/features/timeline/data/store";
import { AppShell } from "@/shared/layout/AppShell";

export function SavedView() {
  const posts = usePosts();
  const products = useProducts();
  const { saved } = useSaved();
  const { favorites, toggle } = useFavorites();
  const [compact, setCompact] = useState(true);
  const [tab, setTab] = useState("Semua");
  const [open, setOpen] = useState<string | null>(null);
  const [notice, setNotice] = useState("");
  const say = (t: string) => { setNotice(t); setTimeout(() => setNotice(""), 2500); };

  const savedPosts = saved.map((id) => ({ id, post: posts.find((p) => p.id === id) }));
  const favs = favorites.map((id) => products.find((p) => p.id === id)).filter((p): p is Product => !!p).filter((p) => tab === "Semua" || p.type === (tab === "Jual" ? "Dijual" : "Sewa"));
  const selected = products.find((p) => p.id === open);

  return (
    <AppShell>
      <div className="mx-auto grid max-w-[1240px] gap-4 px-4 py-4 lg:h-[calc(100dvh-5rem)] lg:grid-cols-[1.4fr_1fr]">
        <section className="glass flex min-h-0 flex-col rounded-3xl p-5">
          <div className="flex items-center justify-between">
            <h1 className="text-[22px] font-bold">Postingan tersimpan</h1>
            <button onClick={() => setCompact(!compact)} aria-label={compact ? "Tampilan kartu" : "Tampilan daftar"} className="glass-btn size-10 rounded-full">{compact ? "☰" : "▭"}</button>
          </div>
          <div className="mt-3 min-h-0 flex-1 overflow-y-auto">
            {savedPosts.length === 0 ? (
              <p className="py-16 text-center text-sm text-slate-500">Belum ada postingan tersimpan. Ketuk ikon bintang pada postingan untuk menyimpannya.</p>
            ) : compact ? (
              <div className="overflow-hidden rounded-2xl bg-white/70">
                {savedPosts.map(({ id, post }) => post ? <PostCard key={id} post={post} variant="row" /> : (
                  <p key={id} className="flex items-center justify-between border-b px-5 py-4 text-sm text-slate-500">Postingan sudah tidak tersedia
                    <button onClick={() => say("Buka postingan lalu batal simpan.")} className="font-semibold text-blue-600">Info</button></p>
                ))}
              </div>
            ) : (
              <div className="flex flex-col gap-4">{savedPosts.map(({ id, post }) => post && <PostCard key={id} post={post} notify={say} />)}</div>
            )}
          </div>
        </section>

        <section className="glass flex min-h-0 flex-col rounded-3xl p-5">
          <div className="flex items-center justify-between gap-2">
            <h2 className="text-[22px] font-bold">Barang Favorit</h2>
            <div className="glass grid grid-cols-3 gap-1 rounded-full p-1">
              {["Semua", "Jual", "Sewa"].map((t) => <button key={t} onClick={() => setTab(t)} className={`rounded-full px-3 py-1 text-xs font-bold ${tab === t ? "bg-orange-700 text-white" : ""}`}>{t}</button>)}
            </div>
          </div>
          <div className="mt-3 min-h-0 flex-1 overflow-y-auto">
            {favs.length === 0 ? (
              <p className="py-16 text-center text-sm text-slate-500">Belum ada favorit. Ketuk ikon hati pada barang untuk menyimpannya.</p>
            ) : (
              <div className="grid grid-cols-2 gap-3">
                {favs.map((p) => <ProductCard key={p.id} product={p} query="" liked onLike={() => toggle(p.id)} onOpen={() => setOpen(p.id)} />)}
              </div>
            )}
          </div>
        </section>
      </div>
      {selected && <ProductDetail key={selected.id} product={selected} liked={favorites.includes(selected.id)} onLike={() => toggle(selected.id)} onClose={() => setOpen(null)} />}
      {notice && <p role="status" className="glass fixed bottom-24 left-1/2 z-[60] -translate-x-1/2 rounded-full px-5 py-2.5 text-sm font-semibold">{notice}</p>}
    </AppShell>
  );
}

