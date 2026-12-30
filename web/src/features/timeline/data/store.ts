"use client";
import { useSyncExternalStore } from "react";
import { useLocal } from "@/core/storage/useLocal";
import type { Post, UserComment } from "../domain/post";
import { posts as seed } from "./posts";

// Postingan milik pengguna aktif (user-1) sebagai contoh di profil dan Saved
const mine = (id: string, title: string, content: string, tags: string[], ageMin: number, up: number, anonymous = false): Post => ({
  id, author: "alexanderdraco", anonymous, official: false, title, content, tags, images: [], ageMin, expiresMin: 43200, up, down: 0, comments: 0, closed: false, edited: false, link: null,
});
const own = [
  mine("u1", "Ada yang pernah pakai ESP32 buat tugas IoT? Bingung milih sensor suhu", "Butuh rekomendasi sensor suhu yang akurat dan murah untuk praktikum.", ["Diskusi"], 180, 12),
  mine("u2", "Jadwal pinjam alat lab elektro minggu ini", "Ada yang tahu jam buka lab elektro minggu ini?", ["Informasi"], 5760, 21),
  mine("u3", "Rekomendasi materi & kisi-kisi UTS Kalkulus Lanjut Pak Bambang?", "Boleh minta rangkuman bab 3-5? Terima kasih.", ["Akademik"], 1440, 15, true),
];

let created: Post[] = [];
const removed = new Set<string>();
const listeners = new Set<() => void>();
const subscribe = (cb: () => void) => { listeners.add(cb); return () => void listeners.delete(cb); };
const base = [...own, ...seed];
let merged: Post[] = base;
const emit = () => { merged = [...created, ...base].filter((p) => !removed.has(p.id)); listeners.forEach((cb) => cb()); };

export const addPost = (p: Post) => { created = [p, ...created]; emit(); };
export const removePost = (id: string) => { removed.add(id); emit(); };
export const usePosts = () => useSyncExternalStore(subscribe, () => merged, () => base);

export const seedSaved = ["u3", "p5", "p2"];
export function useSaved() {
  const [saved, setSaved] = useLocal<string[]>("wts.saved_posts", seedSaved);
  return { saved, isSaved: (id: string) => saved.includes(id), toggle: (id: string) => setSaved((s) => (s.includes(id) ? s.filter((x) => x !== id) : [id, ...s])) };
}

const noVotes: Record<string, 1 | -1> = {};
export function useVotes(key = "wts.votes") {
  const [votes, setVotes] = useLocal<Record<string, 1 | -1>>(key, noVotes);
  return { votes, vote: (id: string, d: 1 | -1) => setVotes((v) => { const n = { ...v }; if (n[id] === d) delete n[id]; else n[id] = d; return n; }) };
}

const noComments: UserComment[] = [];
export function useUserComments() {
  const [list, set] = useLocal<UserComment[]>("wts.comments", noComments);
  return {
    list,
    add: (post: string, body: string, parent: string | null) => set((l) => [...l, { id: `uc${Date.now()}`, post, parent, body, at: Date.now() }]),
  };
}
