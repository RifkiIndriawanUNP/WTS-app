"use client";

import { useTimelinePosts } from "../../timeline/hooks/use-timeline-posts";
import PostCard from "../../timeline/components/post-card";
import { useSavedPosts } from "../hooks/use-saved-posts";

export default function SavedPreview() {
  const {
    savedPostIds,
    handleToggleSave,
    isLoaded,
  } = useSavedPosts();

const { timelinePosts } = useTimelinePosts();

const savedPosts = timelinePosts.filter((post) =>
  savedPostIds.includes(post.id)
);

  if (!isLoaded) {
    return <main className="min-h-screen bg-slate-100" />;
  }

  return (
    <main className="min-h-screen bg-slate-100 px-4 py-8">
      <div className="mx-auto max-w-3xl">
        <h1 className="mb-2 text-2xl font-bold text-gray-900">
          Postingan Tersimpan
        </h1>

        <p className="mb-6 text-sm text-gray-500">
          Kumpulan postingan yang kamu simpan.
        </p>

        {savedPosts.length > 0 ? (
          <div className="space-y-6">
            {savedPosts.map((post) => (
              <PostCard
                key={post.id}
                post={post}
                isSaved={true}
                onToggleSave={handleToggleSave}
              />
            ))}
          </div>
        ) : (
          <div className="rounded-2xl bg-white p-10 text-center">
            <p className="text-lg font-semibold text-gray-800">
              Belum ada postingan tersimpan
            </p>
            <p className="mt-2 text-sm text-gray-500">
              Postingan yang kamu bookmark akan muncul di sini.
            </p>
          </div>
        )}
      </div>
    </main>
  );
}