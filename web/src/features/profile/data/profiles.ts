import type { Profile } from "../domain/profile";

export const CURRENT_USER_ID = "user-1";

export const profiles: Profile[] = [
  {
    id: "user-1",
    username: "alexanderdraco",
    name: "Alexander Draco",
    major: "Teknik Informatika",
    year: "22",
    bio: "Mahasiswa Teknik Informatika. Senang belajar teknologi dan berbagi informasi seputar kampus.",
    avatar: "",
    cover: "",
    isVerified: true,
    role: "student",
  },
  {
    id: "user-2",
    username: "nadiaputri",
    name: "Nadia Putri",
    major: "Teknik Informatika",
    year: "23",
    bio: "Tertarik dengan programming, IoT, dan kegiatan kampus.",
    avatar: "",
    cover: "",
    isVerified: true,
    role: "student",
  },
  {
    id: "user-3",
    username: "rianpratama",
    name: "Rian Pratama",
    major: "Sistem Informasi",
    year: "22",
    bio: "Senang mengikuti organisasi dan berbagi informasi kegiatan mahasiswa.",
    avatar: "",
    cover: "",
    isVerified: true,
    role: "student",
  },
];