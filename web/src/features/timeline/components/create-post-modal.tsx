"use client";

import Image from "next/image";
import { useState, type FormEvent } from "react";
import type { Post } from "../domain/post";
import { useProfiles } from "../../profile/hooks/use-profiles";

type CreatePostModalProps = {
  categories: string[];
  onClose: () => void;
  onCreate: (post: Post) => boolean;
};

export default function CreatePostModal({
  categories,
  onClose,
  onCreate,
}: CreatePostModalProps) {
  const [category, setCategory] = useState(categories[0] ?? "");
  const [title, setTitle] = useState("");
  const [content, setContent] = useState("");
  const [isAnonymous, setIsAnonymous] = useState(false);
  const [image, setImage] = useState<string>();
  const [readingImage, setReadingImage] = useState(false);

  const { currentProfile } = useProfiles();

  const profileName = currentProfile?.name ?? "";
  const profileMajor = currentProfile?.major ?? "";
  const profileYear = currentProfile?.year ?? "";

  function handleSubmit(e: FormEvent<HTMLFormElement>) {
    e.preventDefault();

    if (!content.trim() || !category || readingImage) return;

    const newPost: Post = {
      id: crypto.randomUUID(),
      authorId: currentProfile?.id,
      isAnonymous,
      author: {
        name: isAnonymous ? "Anonim" : profileName,
        major: isAnonymous ? "" : profileMajor,
        year: isAnonymous ? "" : profileYear,
        avatar: "",
      },
      category,
      title: title.trim(),
      content: content.trim(),
      image,
      time: "Baru saja",
      upvotes: 0,
      comments: 0,
    };

    if (onCreate(newPost)) {
      onClose();
    }
  }

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/40 p-4">
      <form
        onSubmit={handleSubmit}
        role="dialog"
        aria-modal="true"
        aria-labelledby="create-post-title"
        className="max-h-[90vh] w-full max-w-xl overflow-y-auto rounded-2xl bg-white p-6 text-gray-900 shadow-xl"
      >
        {/* Header */}
        <div className="mb-6 flex items-center justify-between">
          <h2
            id="create-post-title"
            className="text-xl font-bold"
          >
            Buat Postingan
          </h2>

          <button
            type="button"
            onClick={onClose}
            aria-label="Tutup"
            className="text-2xl text-gray-500"
          >
            ×
          </button>
        </div>

        {/* Identitas pengguna */}
        <div className="mb-6 flex items-center gap-3">
          <div className="flex h-12 w-12 items-center justify-center overflow-hidden rounded-full bg-blue-100 font-bold text-blue-600">
            {!isAnonymous && currentProfile?.avatar ? (
              <Image
                src={currentProfile.avatar}
                alt={profileName}
                width={48}
                height={48}
                unoptimized
                className="h-full w-full object-cover"
              />
            ) : (
              isAnonymous ? "?" : profileName.charAt(0)
            )}
          </div>

          <div>
            <p className="font-semibold">
              {isAnonymous ? "Anonim" : profileName}
            </p>

            {!isAnonymous && (
              <p className="text-sm text-gray-500">
                {profileMajor} &apos;{profileYear}
              </p>
            )}
          </div>

          <label className="ml-auto flex cursor-pointer flex-col items-center gap-1 text-xs text-gray-500">
            <input
              type="checkbox"
              checked={isAnonymous}
              onChange={(e) => setIsAnonymous(e.target.checked)}
              className="h-5 w-5 accent-blue-600"
            />
            Anonymous
          </label>
        </div>

        {/* Kategori */}
        <p className="mb-3 font-semibold">
          Kategori <span className="text-red-500">*</span>
        </p>

        <div className="mb-5 flex flex-wrap gap-2">
          {categories.map((item) => (
            <button
              key={item}
              type="button"
              onClick={() => setCategory(item)}
              className={`rounded-full border px-4 py-2 text-sm ${
                category === item
                  ? "border-blue-600 bg-blue-600 text-white"
                  : "border-gray-200 bg-white text-gray-700"
              }`}
            >
              {item}
            </button>
          ))}
        </div>

        {/* Isi postingan */}
        <div className="rounded-2xl border border-gray-200 p-4">
          <input
            type="text"
            placeholder="Judul (opsional)"
            value={title}
            onChange={(e) => setTitle(e.target.value)}
            className="w-full border-b border-gray-100 pb-3 text-lg font-bold outline-none"
          />

          <textarea
            placeholder="Tulis isi postingan..."
            value={content}
            onChange={(e) => setContent(e.target.value)}
            required
            rows={5}
            className="mt-3 w-full resize-none text-sm outline-none"
          />

          {/* Lampiran gambar */}
          <label className="inline-flex h-16 w-16 cursor-pointer items-center justify-center rounded-xl border-2 border-dashed border-blue-300 text-3xl text-blue-600">
            +
            <input
              type="file"
              accept="image/*"
              className="hidden"
              onChange={(e) => {
                const file = e.target.files?.[0];

                if (!file) return;

                const reader = new FileReader();

                setReadingImage(true);

                reader.onload = () => {
                  setImage(reader.result as string);
                  setReadingImage(false);
                };

                reader.onerror = () => {
                  setReadingImage(false);
                };

                reader.readAsDataURL(file);
              }}
            />
          </label>

          {/* Preview lampiran */}
          {image && (
            <div className="mt-3">
              <Image
                src={image}
                alt="Preview lampiran"
                width={640}
                height={400}
                unoptimized
                className="max-h-48 w-auto rounded-lg object-contain"
              />

              <button
                type="button"
                onClick={() => setImage(undefined)}
                className="mt-2 text-sm text-red-500"
              >
                Hapus gambar
              </button>
            </div>
          )}
        </div>

        {/* Tombol posting */}
        <div className="mt-5 flex justify-end">
          <button
            type="submit"
            disabled={!content.trim() || !category || readingImage}
            className="rounded-full bg-blue-600 px-6 py-3 font-semibold text-white disabled:opacity-50"
          >
            Posting
          </button>
        </div>
      </form>
    </div>
  );
}