"use client";

import Image from "next/image";
import Link from "next/link";
import { useState } from "react";
import type { Post } from "../domain/post";
import { usePostComments } from "../hooks/use-post-comments";
import { useProfiles } from "../../profile/hooks/use-profiles";

type PostCardProps = {
  post: Post;
  isSaved: boolean;
  onToggleSave: (postId: string) => void;
  onOpenDetail?: (postId: string) => void;
};

export default function PostCard({
  post,
  isSaved,
  onToggleSave,
  onOpenDetail,
}: PostCardProps) {
  const [vote, setVote] = useState<0 | 1 | -1>(0);
  const [showComments, setShowComments] = useState(false);
  const [commentText, setCommentText] = useState("");

  const { comments, addComment } = usePostComments(post.id);
  const { allProfiles, currentProfile } = useProfiles();

  const displayedVotes = post.upvotes + vote;

  const isAnonymous =
    post.isAnonymous ?? post.author.name === "Anonim";

  const authorProfile = isAnonymous
    ? undefined
    : allProfiles.find(
        (profile) => profile.id === post.authorId
      );

  const profileHref = authorProfile
    ? authorProfile.id === currentProfile?.id
      ? "/preview/profile"
      : `/preview/profile/${authorProfile.username}`
    : null;

  const authorInfo = (
    <>
      <div className="flex h-11 w-11 shrink-0 items-center justify-center overflow-hidden rounded-full bg-blue-100 font-semibold text-blue-600">
        {!isAnonymous && post.author.avatar ? (
          <Image
            src={post.author.avatar}
            alt={post.author.name}
            width={44}
            height={44}
            unoptimized
            className="h-full w-full object-cover"
          />
        ) : (
          isAnonymous ? "?" : post.author.name.charAt(0)
        )}
      </div>

      <div>
        <h3 className="font-semibold text-gray-900">
          {post.author.name}
        </h3>

        <p className="text-sm text-gray-500">
          {isAnonymous
            ? post.time
            : `${post.author.major} '${post.author.year} · ${post.time}`}
        </p>
      </div>
    </>
  );

  return (
    <article className="overflow-hidden rounded-2xl bg-white shadow-sm">
      {/* Informasi pengguna */}
      <div className="p-5">
        <div className="flex items-center gap-3">
          {profileHref ? (
            <Link
              href={profileHref}
              className="flex items-center gap-3 hover:opacity-80"
            >
              {authorInfo}
            </Link>
          ) : (
            <div className="flex items-center gap-3">
              {authorInfo}
            </div>
          )}

          <button className="ml-auto text-xl text-gray-500">
            ⋯
          </button>
        </div>

        {/* Kategori */}
        <span className="mt-4 inline-block rounded-full bg-blue-100 px-4 py-1 text-sm text-blue-600">
          {post.category}
        </span>

        {/* Judul */}
        {post.title && (
          <h2 className="mt-3 text-xl font-bold text-gray-900">
            {onOpenDetail ? (
              <button
                type="button"
                onClick={() => onOpenDetail(post.id)}
                className="text-left hover:text-blue-600"
              >
                {post.title}
              </button>
            ) : (
              post.title
            )}
          </h2>
        )}

        {/* Isi postingan */}
        <p className="mt-2 text-sm text-gray-600">
          {onOpenDetail ? (
            <button
              type="button"
              onClick={() => onOpenDetail(post.id)}
              className="text-left"
            >
              {post.content}
            </button>
          ) : (
            post.content
          )}
        </p>
      </div>

      {/* Area gambar */}
      <div className="flex h-72 items-center justify-center bg-gradient-to-br from-blue-200 to-purple-200">
        {post.image ? (
          <Image
            src={post.image}
            alt="Gambar postingan"
            width={800}
            height={450}
            unoptimized
            className="h-full w-full object-cover"
          />
        ) : (
          <span className="text-4xl text-blue-600">▧</span>
        )}
      </div>

      {/* Interaksi */}
      <div className="flex items-center gap-6 p-5 text-gray-700">
        <button
          onClick={() => setVote(vote === 1 ? 0 : 1)}
          className={`font-semibold ${
            vote === 1 ? "text-blue-600" : ""
          }`}
        >
          ↑ {displayedVotes}
        </button>

        <button
          onClick={() => setVote(vote === -1 ? 0 : -1)}
          className={`font-semibold ${
            vote === -1 ? "text-red-600" : ""
          }`}
        >
          ↓
        </button>

        <button
          onClick={() => {
            if (onOpenDetail) {
              onOpenDetail(post.id);
            } else {
              setShowComments(!showComments);
            }
          }}
          className="font-semibold"
        >
          ◯ {post.comments + comments.length}
        </button>

        <button
          onClick={() => onToggleSave(post.id)}
          title={
            isSaved
              ? "Hapus dari simpanan"
              : "Simpan postingan"
          }
          className={`ml-auto text-xl ${
            isSaved ? "text-blue-600" : "text-gray-500"
          }`}
        >
          ♧
        </button>
      </div>

      {/* Komentar langsung */}
      {showComments && !onOpenDetail && (
        <div className="border-t p-5">
          <h3 className="mb-3 rounded-lg bg-slate-100 p-3 text-sm font-semibold text-black">
            Komentar
          </h3>

          {comments.map((comment, index) => (
            <p
              key={index}
              className="mb-2 rounded-lg bg-slate-100 p-3 text-sm text-gray-900"
            >
              {comment}
            </p>
          ))}

          <form
            onSubmit={(e) => {
              e.preventDefault();

              if (!commentText.trim()) return;

              if (addComment(commentText)) {
                setCommentText("");
              } else {
                alert("Komentar gagal disimpan.");
              }
            }}
            className="mt-4 flex gap-2"
          >
            <input
              type="text"
              value={commentText}
              onChange={(e) => setCommentText(e.target.value)}
              placeholder="Tulis komentar..."
              className="min-w-0 flex-1 rounded-full bg-slate-100 px-4 py-2 text-gray-900 outline-none"
            />

            <button
              type="submit"
              className="rounded-full bg-blue-600 px-5 py-2 text-white"
            >
              Kirim
            </button>
          </form>
        </div>
      )}
    </article>
  );
}