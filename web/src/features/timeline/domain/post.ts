export type Post = {
  id: string; author: string; anonymous: boolean; official: boolean; title: string; content: string; tags: string[];
  images: string[]; ageMin: number; expiresMin: number; up: number; down: number; comments: number;
  closed: boolean; edited: boolean; link: string | null;
};
export type SeedComment = { id: string; post: string; author: string; body: string; parent: string | null; minutes: number; up: number; down: number; deleted: boolean };
export type UserComment = { id: string; post: string; parent: string | null; body: string; at: number };

export const timeAgo = (min: number) =>
  min < 1 ? "Baru saja" : min < 60 ? `${Math.floor(min)} mnt lalu` : min < 1440 ? `${Math.floor(min / 60)} jam lalu` : `${Math.floor(min / 1440)} hari lalu`;
export const score = (p: Post, mine = 0) => p.up - p.down + mine;

// Warna tiap tag (kelas lengkap agar terbaca Tailwind)
const tagColors: Record<string, string> = {
  Kuesioner: "bg-violet-100 text-violet-700", Informasi: "bg-sky-100 text-sky-700", Organisasi: "bg-pink-100 text-pink-700",
  Tugas: "bg-amber-100 text-amber-700", WTB: "bg-emerald-100 text-emerald-700", "Event/Lomba": "bg-rose-100 text-rose-700",
  Akademik: "bg-indigo-100 text-indigo-700", "Magang/Loker": "bg-teal-100 text-teal-700", "Kehilangan/Penemuan": "bg-orange-100 text-orange-700",
  Diskusi: "bg-blue-100 text-blue-700", Lainnya: "bg-slate-200 text-slate-700",
};
export const tagColor = (t: string) => tagColors[t] ?? "bg-slate-200 text-slate-700";
