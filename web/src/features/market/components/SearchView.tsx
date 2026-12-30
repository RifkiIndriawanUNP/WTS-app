"use client";
import { useRouter, useSearchParams } from "next/navigation";
import { useState } from "react";
import { AppShell } from "@/shared/layout/AppShell";
import { useFavorites, useProducts } from "../data/store";
import { sorts } from "../hooks/useMarket";
import type { Product } from "../domain/product";
import { FilterOverlay } from "./FilterOverlay";
import { ProductCard } from "./ProductCard";
import { ProductDetail } from "./ProductDetail";
import { SearchBox } from "./SearchBox";
import { SortMenu } from "./SortMenu";

const match: Record<string, (p: Product, v: string) => boolean> = {
  Kategori: (p, v) => p.category === v,
  Jenis: (p, v) => p.type === v,
  Kondisi: (p, v) => p.condition === v,
  "Titik COD": (p, v) => p.pickup === v,
  Penawaran: (p) => p.negotiable,
};

export function SearchView() {
  const router = useRouter();
  const products = useProducts();
  const params = useSearchParams();
  const q = params.get("q") ?? "";
  const filter = Object.fromEntries(Object.keys(match).flatMap((k) => (params.get(k) ? [[k, params.get(k)!]] : [])));
  const active = Object.entries(filter);
  const [sort, setSort] = useState("Terpopuler");
  const [filtering, setFiltering] = useState(false);
  const { favorites, toggle } = useFavorites();
  const [paging, setPaging] = useState({ key: "", page: 1 });

  // q, filter, dan produk terbuka disimpan di URL agar tombol kembali berfungsi
  const url = (next: Record<string, string>) => `/market/search?${new URLSearchParams(next)}`;
  const go = (next: Record<string, string>) => window.history.pushState(null, "", url(next));
  const base: Record<string, string> = { ...filter, ...(q && { q }) };
  const tab = filter.Jenis ?? "Semua";
  const list = products
    .filter((p) => p.title.toLowerCase().includes(q.toLowerCase()))
    .filter((p) => active.every(([k, v]) => match[k](p, v)))
    .sort(sorts[sort]);
  const key = params.toString().replace(/&?produk=[^&]*/, "") + sort;
  const pages = Math.max(1, Math.ceil(list.length / 20));
  const page = paging.key === key ? Math.min(paging.page, pages) : 1;
  const selected = products.find((p) => p.id === params.get("produk"));
  return (
    <AppShell title="Want to Sell" onFilter={() => setFiltering(true)} filterActive={active.length > 0}
      searchBox={<SearchBox key={q} query={q} onSubmit={(text) => go({ ...filter, q: text })} />}>
      <div className="mx-auto max-w-[950px] p-4">
        <>
            <div className="flex items-center gap-2">
            <button onClick={() => router.push("/market")} aria-label="Kembali ke Market" className="glass-btn size-11 shrink-0 rounded-full text-xl">‹</button>
            <div className="glass grid flex-1 grid-cols-3 gap-2 rounded-full p-1.5">
              {[["Semua", ""], ["Jual", "Dijual"], ["Sewa", "Sewa"]].map(([label, v]) => (
                <button key={label} onClick={() => { const next = { ...base }; if (v) next.Jenis = v; else delete next.Jenis; go(next); }}
                  className={`glass-btn rounded-full py-2 text-sm font-bold ${tab === (v || "Semua") ? "glass-on" : ""}`}>{label}</button>
              ))}
            </div>
            </div>
            <div className="mt-3 flex flex-wrap items-center gap-2">
              {active.map(([k, v]) => (
                <button key={k} aria-label={`Hapus filter ${v}`} onClick={() => { const next = { ...base }; delete next[k]; go(next); }}
                  className="glass-btn rounded-full px-3 py-1.5 text-sm font-semibold">{v} ✕</button>
              ))}
              {active.length > 0 && <button onClick={() => go(q ? { q } : {})} className="text-sm font-bold text-blue-600">Hapus semua</button>}
              <SortMenu value={sort} options={Object.keys(sorts)} onChange={setSort} />
            </div>
            {list.length === 0 && <p className="py-20 text-center text-sm text-slate-500">Barang tidak ditemukan. Coba kata kunci lain atau ubah filter.</p>}
            <div className="mt-4 grid grid-cols-2 gap-2.5 md:grid-cols-3 lg:grid-cols-4">
              {list.slice((page - 1) * 20, page * 20).map((p) => (
                <ProductCard key={p.id} product={p} query={q} liked={favorites.includes(p.id)} onLike={() => toggle(p.id)} onOpen={() => go({ ...base, produk: p.id })} />
              ))}
            </div>
            {pages > 1 && (
              <nav aria-label="Halaman" className="mt-6 flex justify-center gap-2">
                {Array.from({ length: pages }, (_, i) => i + 1).map((n) => (
                  <button key={n} onClick={() => { setPaging({ key, page: n }); window.scrollTo({ top: 0 }); }}
                    className={`glass-btn size-9 rounded-lg text-sm font-semibold ${n === page ? "glass-on" : ""}`}>{n}</button>
                ))}
              </nav>
            )}
        </>
      </div>
      {filtering && <FilterOverlay value={filter} onClose={() => setFiltering(false)}
        onApply={(v) => go({ ...Object.fromEntries(Object.entries(v).filter(([, x]) => x)), ...(q && { q }) })} />}
      {selected && <ProductDetail key={selected.id} product={selected} liked={favorites.includes(selected.id)} onLike={() => toggle(selected.id)} onClose={() => go(base)} />}
    </AppShell>
  );
}
