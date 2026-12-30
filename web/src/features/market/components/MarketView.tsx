"use client";
import { usePathname, useRouter, useSearchParams } from "next/navigation";
import { useState } from "react";
import { AppShell } from "@/shared/layout/AppShell";
import { FilterOverlay } from "./FilterOverlay";
import { useProducts } from "../data/store";
import { SellOverlay } from "./SellOverlay";
import { sorts, useMarket } from "../hooks/useMarket";
import { ProductCard } from "./ProductCard";
import { ProductDetail } from "./ProductDetail";
import { SearchBox } from "./SearchBox";
import { ShortcutOverlay } from "./ShortcutOverlay";
import { SortMenu } from "./SortMenu";
import { useStored } from "@/core/storage/useStored";

const defaultShortcuts = ["Elektronik", "Buku/Modul", "Pakaian/Almamater", "Perlengkapan Kos"];

export function MarketView() {
  const m = useMarket();
  const products = useProducts();
  const selling = useSearchParams().get("buat") === "1";
  const [posted, setPosted] = useState(false);
  const router = useRouter();
  const [editing, setEditing] = useState(false);
  const [shortcuts, saveShortcuts] = useStored("wts.market_shortcuts", defaultShortcuts);
  const [filtering, setFiltering] = useState(false);
  // URL /market/[id] menentukan overlay yang terbuka
  const id = usePathname().split("/")[2];
  const selected = products.find((p) => p.id === id);
  const go = (url: string) => window.history.pushState(null, "", url);

  return (
    <AppShell title="Want to Sell" searchBox={<SearchBox onSubmit={(q) => router.push(`/market/search?${new URLSearchParams({ q })}`)} />} onFilter={() => setFiltering(true)} filterActive={Object.values(m.filter).some(Boolean)} fab="sell">
      <div className="mx-auto max-w-[950px] px-4 py-4">
        <div className="flex flex-wrap items-center gap-2.5">
          {["Semua", ...shortcuts].map((c) => (
            <button key={c} onClick={() => m.setCategory(c)} aria-pressed={c === m.category}
              className={`glass-btn rounded-full px-4 py-1.5 text-sm font-semibold ${c === m.category ? "glass-on" : "text-slate-600"}`}>
              {c}
            </button>
          ))}
          <button onClick={() => setEditing(true)} aria-label="Edit pintasan" className="glass rounded-full px-4 py-1.5 text-sm font-semibold">+</button>
          <SortMenu value={m.sort} options={Object.keys(sorts)} onChange={m.setSort} />
        </div>

        {m.list.length === 0 ? (
          <p className="py-20 text-center text-sm text-slate-500">Barang tidak ditemukan. Coba kata kunci atau kategori lain.</p>
        ) : (
          <div className="mt-4 grid grid-cols-2 gap-2.5 md:grid-cols-3 lg:grid-cols-4">
            {m.visible.map((p) => (
              <ProductCard
                key={p.id}
                product={p}
                query={m.query}
                liked={m.favorites.includes(p.id)}
                onLike={() => m.toggleFavorite(p.id)}
                onOpen={() => go(`/market/${p.id}`)}
              />
            ))}
          </div>
        )}
        {m.pages > 1 && (
          <nav aria-label="Halaman" className="mt-6 flex justify-center gap-2">
            {Array.from({ length: m.pages }, (_, i) => i + 1).map((n) => (
              <button key={n} onClick={() => m.setPage(n)} aria-current={n === m.page ? "page" : undefined}
                className={`size-9 rounded-lg text-sm font-semibold ${n === m.page ? "bg-orange-700 text-white" : "glass"}`}>{n}</button>
            ))}
          </nav>
        )}
      </div>

      {editing && <ShortcutOverlay value={shortcuts} onChange={saveShortcuts} onClose={() => setEditing(false)} />}
      {filtering && <FilterOverlay value={m.filter} onApply={m.setFilter} onClose={() => setFiltering(false)} />}

      {selling && (
        <SellOverlay
          onClose={() => go("/market")}
          onPosted={() => {
            go("/market");
            m.setSort("Terbaru");
            m.setCategory("Semua");
            m.setFilter({});
            m.setQuery("");
            setPosted(true);
            setTimeout(() => setPosted(false), 2500);
          }}
        />
      )}
      {posted && <p role="status" className="glass fixed bottom-24 left-1/2 z-[60] -translate-x-1/2 rounded-full px-5 py-2.5 text-sm font-semibold">Barang berhasil diposting.</p>}

      {selected && (
        <ProductDetail
          key={selected.id}
          product={selected}
          liked={m.favorites.includes(selected.id)}
          onLike={() => m.toggleFavorite(selected.id)}
          onClose={() => go("/market")}
        />
      )}
    </AppShell>
  );
}
