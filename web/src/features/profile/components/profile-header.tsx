"use client";

import Image from "next/image";
import type { Profile } from "../domain/profile";

type ProfileHeaderProps = {
  profile: Profile;
  isOwnProfile: boolean;
  activeTab: "posts" | "market";
  onTabChange: (tab: "posts" | "market") => void;
  onEdit: () => void;
  onShare: () => void;
  onChat: () => void;
};

export default function ProfileHeader({
  profile,
  isOwnProfile,
  activeTab,
  onTabChange,
  onEdit,
  onShare,
  onChat,
}: ProfileHeaderProps) {
  const initials = profile.name
    .split(" ")
    .slice(0, 2)
    .map((word) => word.charAt(0))
    .join("")
    .toUpperCase();

  return (
    <section className="overflow-hidden rounded-2xl bg-white text-gray-900 shadow-sm">
      {/* Foto sampul */}
      <div className="h-48 overflow-hidden rounded-2xl bg-gradient-to-br from-blue-300 via-indigo-300 to-purple-200 sm:h-80">
        {profile.cover && (
          <Image
            src={profile.cover}
            alt="Foto sampul profil"
            width={1200}
            height={400}
            unoptimized
            className="h-full w-full object-cover"
          />
        )}
      </div>

      {/* Identitas pengguna */}
      <div className="flex flex-wrap items-start gap-6 p-6">
        {/* Avatar */}
        <div className="flex h-28 w-28 shrink-0 items-center justify-center overflow-hidden rounded-full border-4 border-white bg-blue-100 text-3xl font-bold text-blue-600 shadow-md sm:h-36 sm:w-36">
          {profile.avatar ? (
            <Image
              src={profile.avatar}
              alt={profile.name}
              width={144}
              height={144}
              unoptimized
              className="h-full w-full object-cover"
            />
          ) : (
            initials
          )}
        </div>

        {/* Nama, username, dan bio */}
        <div className="min-w-0 flex-1">
          <h1 className="text-2xl font-bold sm:text-3xl">
            {profile.name}
          </h1>

          <p className="mt-1 text-sm text-gray-500">
            @{profile.username} · {profile.major} &apos;{profile.year}
          </p>

          {profile.isVerified && (
            <span className="mt-2 inline-block rounded-full bg-blue-50 px-3 py-1 text-xs font-medium text-blue-600">
              ✓ Mahasiswa terverifikasi
            </span>
          )}

          <p className="mt-3 max-w-xl break-words text-sm text-gray-700">
            {profile.bio}
          </p>
        </div>

        {/* Tombol aksi profil */}
        <div className="flex items-center gap-2">
          <button
            type="button"
            onClick={onShare}
            className="rounded-full border border-gray-200 px-4 py-2 text-sm hover:bg-slate-50"
          >
            Bagikan
          </button>

          {isOwnProfile ? (
            <button
              type="button"
              onClick={onEdit}
              className="rounded-full border border-blue-600 px-5 py-2 text-sm font-semibold text-blue-600 hover:bg-blue-50"
            >
              Edit Profil
            </button>
          ) : (
            <button
              type="button"
              onClick={onChat}
              className="rounded-full bg-blue-600 px-6 py-2 text-sm font-semibold text-white hover:bg-blue-700"
            >
              Chat
            </button>
          )}
        </div>
      </div>

      {/* Tab profil */}
      <nav className="flex gap-8 border-t px-6">
        <button
          type="button"
          onClick={() => onTabChange("posts")}
          className={`border-b-2 px-4 py-4 text-sm font-semibold ${
            activeTab === "posts"
              ? "border-blue-600 text-blue-600"
              : "border-transparent text-gray-500"
          }`}
        >
          Postingan
        </button>

        <button
          type="button"
          onClick={() => onTabChange("market")}
          className={`border-b-2 px-4 py-4 text-sm font-semibold ${
            activeTab === "market"
              ? "border-blue-600 text-blue-600"
              : "border-transparent text-gray-500"
          }`}
        >
          Market
        </button>
      </nav>
    </section>
  );
}