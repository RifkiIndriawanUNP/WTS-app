"use client";

import { useSyncExternalStore } from "react";
import { useLocal } from "@/core/storage/useLocal";
import type { Product } from "../domain/product";
import { products } from "./products";

// Dummy: barang baru hanya tersimpan selama halaman belum di-refresh
let all = products;
const listeners = new Set<() => void>();
const subscribe = (cb: () => void) => {
  listeners.add(cb);
  return () => void listeners.delete(cb);
};

export const addProduct = (p: Product) => {
  all = [p, ...all];
  listeners.forEach((cb) => cb());
};
export const useProducts = () => useSyncExternalStore(subscribe, () => all, () => products);
export const setProductStatus = (id: string, status: string | null) => {
  all = all.map((p) => (p.id === id ? { ...p, status } : p));
  listeners.forEach((cb) => cb());
};

// Favorit barang: tersimpan di browser, dipakai Market, Pencarian, dan halaman Saved
export const seedFavorites = ["m1", "m4", "m6", "m9"];
export function useFavorites() {
  const [favorites, setFavorites] = useLocal<string[]>("wts.favorites", seedFavorites);
  const toggle = (id: string) => setFavorites((f) => (f.includes(id) ? f.filter((x) => x !== id) : [...f, id]));
  return { favorites, toggle };
}
