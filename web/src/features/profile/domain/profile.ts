export type Profile = {
  id: string; username: string; name: string; major: string; year: string; bio: string;
  avatar: string; isVerified: boolean; official: boolean; role: "student" | "admin" | "moderator";
};
export const prodiList = ["Teknik Informatika", "Sistem Informasi", "Teknik Komputer", "Manajemen", "Akuntansi", "Desain Komunikasi Visual"];
