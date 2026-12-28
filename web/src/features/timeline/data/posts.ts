
import type { Post } from "../domain/post";

export const posts: Post[] = [
  {
    id: "1",
    author: {
      name: "Alexander Draco",
      major: "Teknik Informatika",
      year: "22",
      avatar: "",
    },
    category: "Diskusi",
    title:
      "Rekomendasi materi & kisi-kisi UTS Kalkulus Lanjut Teknik Sipil Pak Bambang?",
    content:
      "Ada yang punya rekomendasi materi untuk persiapan UTS? Boleh berbagi di sini!",
    image: "",
    time: "1 hari lalu",
    upvotes: 42,
    comments: 18,
  },
  {
    id: "2",
    author: {
      name: "Nadia Putri",
      major: "Teknik Informatika",
      year: "23",
      avatar: "",
    },
    category: "Tanya Jawab",
    title: "Ada yang pernah menggunakan ESP32 untuk tugas IoT?",
    content:
      "Aku sedang mencari rekomendasi sensor untuk project IoT. Ada saran?",
    image: "",
    time: "3 jam lalu",
    upvotes: 12,
    comments: 5,
  },
  {
    id: "3",
    author: {
      name: "Rian Pratama",
      major: "Sistem Informasi",
      year: "22",
      avatar: "",
    },
    category: "Info Kampus",
    title: "Informasi kegiatan kampus minggu ini",
    content:
      "Ada informasi kegiatan kampus terbaru yang ingin dibagikan.",
    image: "",
    time: "5 jam lalu",
    upvotes: 8,
    comments: 3,
  },
];
