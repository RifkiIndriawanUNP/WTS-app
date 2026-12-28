export type Profile = {
  id: string;
  username: string;
  name: string;
  major: string;
  year: string;
  bio: string;
  avatar: string;
  cover: string;
  isVerified: boolean;
  role: "student" | "admin" | "moderator";
};