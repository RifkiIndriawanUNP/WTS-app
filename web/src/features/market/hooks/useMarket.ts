import { useState } from "react";
import { useFavorites, useProducts } from "../data/store";
import { categories } from "../data/products";
import type { Product } from "../domain/product";

export const sorts: Record<string, (a: Product, b: Product) => number> = {
  Terpopuler: (a, b) => b.likes - a.likes,
  Terbaru: (a, b) => a.ageHours - b.ageHours,
  "Harga terendah": (a, b) => a.price - b.price,
  "Harga tertinggi": (a, b) => b.price - a.price,
};

export function useMarket() {
  const products = useProducts();
  const [category, setCategory] = useState(categories[0]);
  const [sort, setSort] = useState("Terpopuler");
  const [query, setQuery] = useState("");
  const { favorites, toggle: toggleFavorite } = useFavorites();

  const [tab, setTab] = useState("Semua");
  const [filter, setFilter] = useState<Record<string, string>>({});

  const list = products
    .filter((p) => category === "Semua" || p.category === category)
    .filter((p) => p.title.toLowerCase().includes(query.trim().toLowerCase()))
    .filter((p) => !filter.Kategori || p.category === filter.Kategori)
    .filter((p) => !filter.Jenis || p.type === filter.Jenis)
    .filter((p) => !filter.Kondisi || p.condition === filter.Kondisi)
    .filter((p) => !filter["Titik COD"] || p.pickup === filter["Titik COD"])
    .filter((p) => !filter.Penawaran || p.negotiable)
    .filter((p) => tab === "Semua" || p.type === (tab === "Jual" ? "Dijual" : "Sewa"))
    .sort(sorts[sort]);

  // halaman kembali ke 1 setiap kali kriteria berubah
  const key = JSON.stringify([category, sort, query, filter, tab]);
  const [paging, setPaging] = useState({ key, page: 1 });
  const pages = Math.max(1, Math.ceil(list.length / 20));
  const page = paging.key === key ? Math.min(paging.page, pages) : 1;
  const visible = list.slice((page - 1) * 20, page * 20);
  const setPage = (n: number) => {
    setPaging({ key, page: n });
    window.scrollTo({ top: 0 });
  };


  return { tab, setTab, page, pages, visible, setPage, filter, setFilter, list, category, setCategory, sort, setSort, query, setQuery, favorites, toggleFavorite };
}
