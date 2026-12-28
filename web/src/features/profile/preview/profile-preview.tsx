"use client";

import { useState } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { profiles, CURRENT_USER_ID } from "../data/profiles";
import type { Profile } from "../domain/profile";
import ProfileHeader from "../components/profile-header";
import EditProfileModal from "../components/edit-profile-modal";
import { useProfiles } from "../hooks/use-profiles";
import PostCard from "../../timeline/components/post-card";
import { useTimelinePosts } from "../../timeline/hooks/use-timeline-posts";
import { useSavedPosts } from "../../saved/hooks/use-saved-posts";
import { useCommentHistory } from "../../timeline/hooks/use-post-comments";

type ProfilePreviewProps = {
  username?: string;
};

export default function ProfilePreview({
  username,
}: ProfilePreviewProps) {
  const router = useRouter();

  const [activeTab, setActiveTab] =
    useState<"posts" | "market">("posts");

  const [showEditProfile, setShowEditProfile] =
    useState(false);

  const { allProfiles, currentProfile, saveProfile } =
    useProfiles();

  const { timelinePosts } = useTimelinePosts();

  const { commentHistory } = useCommentHistory(
  timelinePosts.map((post) => post.id)
);

  const { savedPostIds, handleToggleSave } =
    useSavedPosts();

  const originalUser = profiles.find(
    (user) => user.username === username
  );

  const profile = username
    ? allProfiles.find((user) => user.username === username) ??
      allProfiles.find((user) => user.id === originalUser?.id)
    : currentProfile;

  if (!profile) {
    return (
      <main className="min-h-screen bg-slate-100 p-8">
        <p className="text-center text-gray-600">
          Pengguna tidak ditemukan.
        </p>
      </main>
    );
  }

  const isOwnProfile = profile.id === CURRENT_USER_ID;

  const profilePosts = timelinePosts.filter(
  (post) =>
    post.authorId === profile.id &&
    (isOwnProfile || !post.isAnonymous)
);

  function handleSaveProfile(updatedProfile: Profile) {
    if (!saveProfile(updatedProfile)) {
      return false;
    }

    if (username) {
      router.replace("/preview/profile");
    }

    return true;
  }

  return (
    <main className="min-h-screen bg-slate-100 text-gray-900">
      {/* Header */}
      <header className="sticky top-0 z-10 border-b bg-white px-6 py-4">
        <div className="mx-auto flex max-w-6xl items-center justify-between gap-4">
          <Link
            href="/preview/timeline"
            className="text-xl font-bold text-blue-600"
          >
            Want to Share
          </Link>

          <div className="flex gap-4 text-sm font-semibold">
            <Link href="/preview/timeline">
              Home
            </Link>

            <Link href="/preview/saved">
              Saved
            </Link>
          </div>
        </div>
      </header>

      {/* Konten profil */}
      <div className="mx-auto max-w-6xl px-4 py-6">
        <ProfileHeader
          profile={profile}
          isOwnProfile={isOwnProfile}
          activeTab={activeTab}
          onTabChange={setActiveTab}
          onEdit={() => setShowEditProfile(true)}
         onShare={async () => {
  const url =
    `${window.location.origin}/preview/profile/${profile.username}`;

  try {
    await navigator.clipboard.writeText(url);

    alert("Tautan profil berhasil disalin.");
  } catch {
    window.prompt("Salin tautan profil:", url);
  }
}}
          onChat={() =>
            alert("Fitur Chat dikerjakan oleh anggota tim lain.")
          }
        />

        <div className="mt-6 grid grid-cols-1 items-start gap-6 lg:grid-cols-3">
          {/* Riwayat komentar */}
<aside className="rounded-2xl bg-white p-5 shadow-sm">
  <h2 className="mb-4 text-lg font-bold">
    Komentar
  </h2>

  {isOwnProfile && commentHistory.length > 0 ? (
    <div className="max-h-96 space-y-4 overflow-y-auto">
      {commentHistory.map((comment, index) => {
        const post = timelinePosts.find(
          (item) => item.id === comment.postId
        );

        return (
          <div
            key={`${comment.postId}-${index}`}
            className="rounded-xl bg-slate-100 p-4"
          >
            <p className="text-xs font-semibold text-blue-600">
              {post?.title || post?.content || "Postingan"}
            </p>

            <p className="mt-2 break-words text-sm text-gray-700">
              {comment.content}
            </p>
          </div>
        );
      })}
    </div>
  ) : (
    <div className="py-6 text-center">
      <p className="font-semibold text-gray-700">
        Belum ada komentar
      </p>

      <p className="mt-2 text-sm text-gray-500">
        Riwayat komentar akan tampil di sini.
      </p>
    </div>
  )}
</aside>

          {/* Daftar postingan dan market */}
          <section className="space-y-6 lg:col-span-2">
            {activeTab === "posts" ? (
              profilePosts.length > 0 ? (
                profilePosts.map((post) => (
                  <PostCard
                    key={post.id}
                    post={post}
                    isSaved={savedPostIds.includes(post.id)}
                    onToggleSave={handleToggleSave}
                  />
                ))
              ) : (
                <div className="rounded-2xl bg-white p-10 text-center shadow-sm">
                  <h3 className="font-semibold">
                    Belum ada postingan
                  </h3>

                  <p className="mt-2 text-sm text-gray-500">
                    Postingan pengguna akan tampil di sini.
                  </p>
                </div>
              )
            ) : (
              <div className="rounded-2xl bg-white p-10 text-center shadow-sm">
                <h3 className="font-semibold">
                  Market
                </h3>

                <p className="mt-2 text-sm text-gray-500">
                  Fitur Market dikerjakan oleh anggota tim lain.
                </p>
              </div>
            )}
          </section>
        </div>
      </div>

      {/* Overlay Edit Profil */}
      {showEditProfile && isOwnProfile && (
        <EditProfileModal
          profile={profile}
          existingUsernames={allProfiles
            .filter((user) => user.id !== profile.id)
            .map((user) => user.username)}
          onClose={() => setShowEditProfile(false)}
          onSave={handleSaveProfile}
        />
      )}
    </main>
  );
}