"use client";

import Image from "next/image";
import { useState } from "react";
import type { Post } from "../domain/post";
import { usePostComments } from "../hooks/use-post-comments";
import { useProfiles } from "../../profile/hooks/use-profiles";

type DiscussionPanelProps = {
  post: Post;
  onClose: () => void;
};

export default function DiscussionPanel({
  post,
  onClose,
}: DiscussionPanelProps) {
  const { comments, addComment } = usePostComments(post.id);
  const { currentProfile } = useProfiles();

  const [commentText, setCommentText] = useState("");
  const [error, setError] = useState("");

  return (
    <section className="flex min-h-96 flex-col rounded-2xl bg-white p-5 text-gray-900 shadow-sm">
      {/* Header diskusi */}
      <div className="mb-5 flex items-center justify-between">
        <h2 className="font-bold">
          Diskusi ({post.comments + comments.length})
        </h2>

        <button
          type="button"
          onClick={onClose}
          aria-label="Tutup diskusi"
          className="text-2xl text-gray-500 hover:text-gray-900"
        >
          ×
        </button>
      </div>

      {/* Daftar komentar */}
      <div className="max-h-96 flex-1 space-y-5 overflow-y-auto">
        {comments.length === 0 && (
          <p className="py-8 text-center text-sm text-gray-400">
            Belum ada komentar baru.
          </p>
        )}

        {comments.map((comment, index) => (
          <div key={index} className="flex gap-3">
            {/* Avatar pengguna */}
            <div className="flex h-9 w-9 shrink-0 items-center justify-center overflow-hidden rounded-full bg-blue-100 text-xs font-bold text-blue-600">
              {currentProfile?.avatar ? (
                <Image
                  src={currentProfile.avatar}
                  alt={currentProfile.name}
                  width={36}
                  height={36}
                  unoptimized
                  className="h-full w-full object-cover"
                />
              ) : (
                currentProfile?.name.charAt(0)
              )}
            </div>

            {/* Isi komentar */}
            <div className="min-w-0">
              <p className="text-sm font-semibold">
                {currentProfile?.name}
              </p>

              <p className="mt-1 break-words text-sm text-gray-600">
                {comment}
              </p>
            </div>
          </div>
        ))}
      </div>

      {/* Form komentar */}
      <form
        onSubmit={(e) => {
          e.preventDefault();

          if (!commentText.trim()) return;

          if (addComment(commentText)) {
            setCommentText("");
            setError("");
          } else {
            setError("Komentar gagal disimpan.");
          }
        }}
        className="mt-6 border-t pt-4"
      >
        {error && (
          <p className="mb-2 text-sm text-red-600">
            {error}
          </p>
        )}

        <div className="flex gap-2">
          <input
            type="text"
            placeholder="Tambah komentar..."
            value={commentText}
            onChange={(e) => setCommentText(e.target.value)}
            className="min-w-0 flex-1 rounded-full bg-slate-100 px-4 py-3 text-sm text-gray-900 outline-none"
          />

          <button
            type="submit"
            disabled={!commentText.trim()}
            className="rounded-full bg-blue-600 px-4 text-sm font-semibold text-white disabled:opacity-50"
          >
            Kirim
          </button>
        </div>
      </form>
    </section>
  );
}