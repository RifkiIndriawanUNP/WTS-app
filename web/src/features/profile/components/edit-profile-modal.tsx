"use client";

import Image from "next/image";
import { useState } from "react";
import type { Profile } from "../domain/profile";

type EditProfileModalProps = {
  profile: Profile;
  existingUsernames: string[];
  onClose: () => void;
  onSave: (profile: Profile) => boolean;
};

export default function EditProfileModal({
  profile,
  existingUsernames,
  onClose,
  onSave,
}: EditProfileModalProps) {
  const [draft, setDraft] = useState(profile);
  const [error, setError] = useState("");
  const [readingImage, setReadingImage] = useState(false);

  const inputClass =
    "mt-1 w-full rounded-xl border border-gray-200 bg-slate-50 px-4 py-3 text-gray-900 outline-none focus:border-blue-600";

  function handleImage(
    file: File | undefined,
    field: "avatar" | "cover"
  ) {
    if (!file) return;

    const reader = new FileReader();

    setReadingImage(true);
    setError("");

    reader.onload = () => {
      if (typeof reader.result === "string") {
        const image = reader.result;

        setDraft((previous) => ({
          ...previous,
          [field]: image,
        }));
      }

      setReadingImage(false);
    };

    reader.onerror = () => {
      setError("Gagal membaca gambar.");
      setReadingImage(false);
    };

    reader.readAsDataURL(file);
  }

  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/40 p-4 backdrop-blur-sm">
      <form
        role="dialog"
        aria-modal="true"
        aria-labelledby="edit-profile-title"
        onSubmit={(e) => {
          e.preventDefault();

          const username = draft.username.trim().toLowerCase();

          if (!/^[a-z0-9_]{3,20}$/.test(username)) {
            setError(
              "Username harus 3–20 karakter, menggunakan huruf, angka, atau underscore."
            );
            return;
          }

          if (existingUsernames.includes(username)) {
            setError("Username sudah digunakan.");
            return;
          }

          if (!draft.name.trim()) {
            setError("Nama wajib diisi.");
            return;
          }

          const updatedProfile = {
            ...draft,
            name: draft.name.trim(),
            username,
            bio: draft.bio.trim(),
          };

          if (onSave(updatedProfile)) {
            onClose();
          } else {
            setError("Gagal menyimpan profil.");
          }
        }}
        className="max-h-[90vh] w-full max-w-xl overflow-y-auto rounded-2xl bg-white p-6 text-gray-900 shadow-xl"
      >
        {/* Header */}
        <div className="mb-6 flex items-center justify-between">
          <h2
            id="edit-profile-title"
            className="text-xl font-bold"
          >
            Edit Profil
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

        {/* Foto sampul */}
        <div className="mb-4 h-36 overflow-hidden rounded-xl bg-gradient-to-br from-blue-300 to-purple-200">
          {draft.cover && (
            <Image
              src={draft.cover}
              alt="Foto sampul"
              width={640}
              height={240}
              unoptimized
              className="h-full w-full object-cover"
            />
          )}
        </div>

        <label className="cursor-pointer text-sm font-semibold text-blue-600">
          Ubah foto sampul

          <input
            type="file"
            accept="image/*"
            disabled={readingImage}
            className="hidden"
            onChange={(e) =>
              handleImage(e.target.files?.[0], "cover")
            }
          />
        </label>

        {/* Foto profil */}
        <div className="my-5 flex items-center gap-4">
          <div className="flex h-20 w-20 items-center justify-center overflow-hidden rounded-full bg-blue-100 font-bold text-blue-600">
            {draft.avatar ? (
              <Image
                src={draft.avatar}
                alt="Avatar"
                width={80}
                height={80}
                unoptimized
                className="h-full w-full object-cover"
              />
            ) : (
              draft.name.charAt(0)
            )}
          </div>

          <div>
            <label className="cursor-pointer text-sm font-semibold text-blue-600">
              Ubah foto profil

              <input
                type="file"
                accept="image/*"
                disabled={readingImage}
                className="hidden"
                onChange={(e) =>
                  handleImage(e.target.files?.[0], "avatar")
                }
              />
            </label>

            <button
              type="button"
              onClick={() =>
                setDraft((previous) => ({
                  ...previous,
                  avatar: "",
                }))
              }
              className="mt-2 block text-sm text-red-500"
            >
              Hapus foto profil
            </button>
          </div>
        </div>

        {/* Data pengguna */}
        <div className="space-y-4">
          <label className="block text-sm font-semibold">
            Nama

            <input
              required
              value={draft.name}
              onChange={(e) =>
                setDraft({ ...draft, name: e.target.value })
              }
              className={inputClass}
            />
          </label>

          <label className="block text-sm font-semibold">
            Username

            <input
              required
              maxLength={20}
              value={draft.username}
              onChange={(e) =>
                setDraft({ ...draft, username: e.target.value })
              }
              className={inputClass}
            />
          </label>

          <label className="block text-sm font-semibold">
            Program studi

            <input
              required
              value={draft.major}
              onChange={(e) =>
                setDraft({ ...draft, major: e.target.value })
              }
              className={inputClass}
            />
          </label>

          <label className="block text-sm font-semibold">
            Angkatan

            <input
              required
              value={draft.year}
              onChange={(e) =>
                setDraft({ ...draft, year: e.target.value })
              }
              className={inputClass}
            />
          </label>

          <label className="block text-sm font-semibold">
            Bio

            <textarea
              rows={3}
              maxLength={160}
              value={draft.bio}
              onChange={(e) =>
                setDraft({ ...draft, bio: e.target.value })
              }
              className={inputClass}
            />

            <span className="text-xs text-gray-400">
              {draft.bio.length}/160
            </span>
          </label>
        </div>

        {/* Pesan error */}
        {error && (
          <p className="mt-4 text-sm text-red-600">
            {error}
          </p>
        )}

        {/* Tombol simpan */}
        <button
          type="submit"
          disabled={readingImage}
          className="mt-6 w-full rounded-full bg-blue-600 py-3 font-semibold text-white hover:bg-blue-700 disabled:opacity-50"
        >
          Simpan Perubahan
        </button>
      </form>
    </div>
  );
}