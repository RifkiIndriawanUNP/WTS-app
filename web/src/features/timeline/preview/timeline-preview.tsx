"use client";

import { useState } from "react";
import type { Post } from "../domain/post";
import PostCard from "../components/post-card";
import CreatePostModal from "../components/create-post-modal";
import DiscussionPanel from "../components/discussion-panel";
import { useTimelinePosts } from "../hooks/use-timeline-posts";
import { useSavedPosts } from "../../saved/hooks/use-saved-posts";

export default function TimelinePreview() {
  const categories = [
    "Semua",
    "Diskusi",
    "Tanya Jawab",
    "Info Kampus",
    "Event",
    "Lomba & Beasiswa",
    "Karier & Magang",
    "Organisasi",
    "Umum",
  ];

  const { timelinePosts, addPost } = useTimelinePosts();

  const { savedPostIds, handleToggleSave } =
    useSavedPosts();

  const [selectedCategory, setSelectedCategory] =
    useState("Semua");

  const [searchQuery, setSearchQuery] = useState("");

  const [showCreatePost, setShowCreatePost] =
    useState(false);

  const [selectedPostId, setSelectedPostId] =
    useState<string | null>(null);

  const selectedPost = timelinePosts.find(
    (post) => post.id === selectedPostId
  );

  function handleCreatePost(post: Post) {
    if (!addPost(post)) {
      alert("Gagal menyimpan postingan.");
      return false;
    }

    setSelectedCategory("Semua");
    setSearchQuery("");
    setSelectedPostId(null);

    return true;
  }

  const filteredPosts = timelinePosts.filter((post) => {
    const matchCategory =
      selectedCategory === "Semua" ||
      post.category === selectedCategory;

    const keyword = searchQuery.toLowerCase();

    const matchSearch =
      post.title.toLowerCase().includes(keyword) ||
      post.content.toLowerCase().includes(keyword) ||
      post.author.name.toLowerCase().includes(keyword);

    return matchCategory && matchSearch;
  });

  return (
    <main className="min-h-screen bg-slate-100">
      {/* Header */}
      <header className="sticky top-0 z-10 border-b bg-white px-6 py-4">
        <div className="mx-auto flex max-w-6xl items-center gap-6">
          <h1 className="shrink-0 text-xl font-bold text-blue-600">
            Want to Share
          </h1>

          <input
            type="search"
            placeholder="Cari postingan..."
            value={searchQuery}
            onChange={(e) => {
              setSearchQuery(e.target.value);
              setSelectedPostId(null);
            }}
            className="min-w-0 w-full rounded-full bg-slate-100 px-5 py-3 text-gray-900 outline-none"
          />
        </div>
      </header>

      <div className="mx-auto max-w-6xl px-4 py-6">
        {/* Kategori */}
        <nav className="mb-6 flex flex-wrap gap-3">
          {categories.map((category) => (
            <button
              key={category}
              onClick={() => {
                setSelectedCategory(category);
                setSelectedPostId(null);
              }}
              className={`rounded-full px-5 py-2 text-sm ${
                selectedCategory === category
                  ? "bg-blue-600 text-white"
                  : "bg-white text-gray-700 hover:bg-blue-50"
              }`}
            >
              {category}
            </button>
          ))}
        </nav>

        {/* Kembali ke Timeline */}
        {selectedPost && (
          <button
            onClick={() => setSelectedPostId(null)}
            className="mb-4 font-semibold text-blue-600"
          >
            ← Kembali ke Timeline
          </button>
        )}

        <div className="grid grid-cols-1 items-start gap-6 lg:grid-cols-3">
          {/* Feed postingan */}
          <section className="flex flex-col gap-6 lg:col-span-2">
            {filteredPosts.length > 0 ? (
              filteredPosts.map((post) => (
                <div
                  key={post.id}
                  className={
                    selectedPost &&
                    post.id !== selectedPost.id
                      ? "hidden"
                      : ""
                  }
                >
                  <PostCard
                    post={post}
                    isSaved={savedPostIds.includes(post.id)}
                    onToggleSave={handleToggleSave}
                    onOpenDetail={setSelectedPostId}
                  />
                </div>
              ))
            ) : (
              <p className="rounded-xl bg-white p-6 text-gray-500">
                Belum ada postingan di kategori ini.
              </p>
            )}
          </section>

          {/* Panel sebelah kanan */}
          <aside>
            {selectedPost ? (
              <DiscussionPanel
                key={selectedPost.id}
                post={selectedPost}
                onClose={() => setSelectedPostId(null)}
              />
            ) : (
              <div className="rounded-2xl bg-white p-5 text-gray-900 shadow-sm">
                <h2 className="mb-4 text-lg font-bold">
                  Postingan Terbaru
                </h2>

                {filteredPosts.map((post) => (
                  <button
                    key={post.id}
                    onClick={() => setSelectedPostId(post.id)}
                    className="block w-full border-b py-4 text-left last:border-0"
                  >
                    <span className="rounded-full bg-blue-100 px-3 py-1 text-xs text-blue-600">
                      {post.category}
                    </span>

                    <h3 className="mt-3 font-semibold hover:text-blue-600">
                      {post.title || post.content}
                    </h3>

                    <p className="mt-2 text-xs text-gray-400">
                      {post.time}
                    </p>
                  </button>
                ))}
              </div>
            )}
          </aside>
        </div>
      </div>

      {/* Tombol buat postingan */}
      <button
        type="button"
        onClick={() => setShowCreatePost(true)}
        title="Buat postingan"
        aria-label="Buat postingan"
        className="fixed bottom-8 right-8 z-20 flex h-16 w-16 items-center justify-center rounded-full bg-blue-600 text-4xl text-white shadow-lg transition hover:bg-blue-700"
      >
        +
      </button>

      {/* Overlay buat postingan */}
      {showCreatePost && (
        <CreatePostModal
          categories={categories.filter(
            (category) => category !== "Semua"
          )}
          onClose={() => setShowCreatePost(false)}
          onCreate={handleCreatePost}
        />
      )}
    </main>
  );
}