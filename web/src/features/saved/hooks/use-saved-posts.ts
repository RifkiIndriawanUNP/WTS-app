"use client";

import { useSyncExternalStore } from "react";

const STORAGE_KEY = "wts-saved-posts";
const CHANGE_EVENT = "wts-saved-posts-changed";

function getSnapshot() {
  try {
    return localStorage.getItem(STORAGE_KEY) ?? "[]";
  } catch {
    return "[]";
  }
}

function getServerSnapshot() {
  return null;
}

function subscribe(onChange: () => void) {
  window.addEventListener("storage", onChange);
  window.addEventListener(CHANGE_EVENT, onChange);

  return () => {
    window.removeEventListener("storage", onChange);
    window.removeEventListener(CHANGE_EVENT, onChange);
  };
}

function parseSavedIds(value: string | null): string[] {
  try {
    const parsed = JSON.parse(value ?? "[]");

    return Array.isArray(parsed)
      ? parsed.filter((id) => typeof id === "string")
      : [];
  } catch {
    return [];
  }
}

export function useSavedPosts() {
  const snapshot = useSyncExternalStore(
    subscribe,
    getSnapshot,
    getServerSnapshot
  );

  const savedPostIds = parseSavedIds(snapshot);
  const isLoaded = snapshot !== null;

  function handleToggleSave(postId: string) {
    const currentIds = parseSavedIds(getSnapshot());

    const updatedIds = currentIds.includes(postId)
      ? currentIds.filter((id) => id !== postId)
      : [...currentIds, postId];

    try {
      localStorage.setItem(
        STORAGE_KEY,
        JSON.stringify(updatedIds)
      );

      window.dispatchEvent(new Event(CHANGE_EVENT));
    } catch {
      alert("Gagal memperbarui bookmark.");
    }
  }

  return {
    savedPostIds,
    handleToggleSave,
    isLoaded,
  };
}