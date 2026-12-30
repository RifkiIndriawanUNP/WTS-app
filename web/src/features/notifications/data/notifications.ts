// Dibuat dari contoh di lib/dummy/dummy_notifications.dart (untuk pengguna aktif), rute disesuaikan dengan web
export type NotifType = "offer" | "reminder" | "comment" | "upvote" | "system" | "status" | "mention" | "message";
export type NotifAction = "approve" | "view" | "depart";
export type Notif = {
  id: string; type: NotifType; category: "general" | "mention" | "market"; title: string; body: string; ageMin: number;
  route?: string; tag?: string; actions: NotifAction[]; room?: string;
};

export const notifications: Notif[] = [
  { id: "n1", type: "offer", category: "market", title: "Nadia Putri mengubah kesepakatan", body: "Rp140.000 untuk Paket ESP32 Starter Kit · Perpustakaan", ageMin: 2, route: "/chat/market/m1", room: "m1", tag: "Perlu tindakan", actions: ["approve", "view"] },
  { id: "n2", type: "reminder", category: "market", title: "Ketemu Berlin 1 jam lagi", body: "Paket barang · Kantin. Tombol Berangkat sudah aktif.", ageMin: 40, route: "/chat/market/m2", room: "m2", actions: ["depart"] },
  { id: "n3", type: "comment", category: "general", title: "5 komentar baru di postinganmu", body: "Ada yang pernah pakai ESP32 buat tugas IoT? Bingung milih sensor suhu", ageMin: 70, route: "/post/u1", actions: [] },
  { id: "n4", type: "upvote", category: "general", title: "Barangmu di-love 12 orang", body: "Barangmu mulai diminati. Cek penawaran yang masuk.", ageMin: 1500, route: "/market/m4", actions: [] },
  { id: "n5", type: "system", category: "general", title: "Email kampus terverifikasi", body: "Kamu sekarang bisa memposting barang dan mengajukan kesepakatan.", ageMin: 1560, actions: [] },
  { id: "n6", type: "status", category: "market", title: "Berlin Camella menyetujui harga", body: "Rp85.000 untuk barang yang kamu jual", ageMin: 1620, route: "/chat/market/m2", actions: [] },
  { id: "n7", type: "mention", category: "mention", title: "@komentator_x menyebutmu", body: "menyebutmu di sebuah komentar", ageMin: 2880, route: "/post/p11", actions: [] },
  { id: "n8", type: "reminder", category: "market", title: "Pengingat masa tayang", body: "Barangmu akan hilang 3 hari lagi. Perpanjang sekarang.", ageMin: 4320, route: "/market/m8", actions: [] },
];

export const seedRead = ["n4", "n5", "n6", "n8"];
