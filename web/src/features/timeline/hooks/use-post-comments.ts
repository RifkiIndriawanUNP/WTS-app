"use client";

import { useSyncExternalStore } from "react";

const CHANGE_EVENT = "wts-comments-changed";

function subscribe(onChange: () => void) {
  window.addEventListener("storage", onChange);
  window.addEventListener(CHANGE_EVENT, onChange);

  return () => {
    window.removeEventListener("storage", onChange);
    window.removeEventListener(CHANGE_EVENT, onChange);
  };
}

function getServerSnapshot() {
  return "[]";
}

function parseComments(value: string): string[] {
  try {
    const parsed = JSON.parse(value);

    return Array.isArray(parsed)
      ? parsed.filter((item) => typeof item === "string")
      : [];
  } catch {
    return [];
  }
}

export function usePostComments(postId: string) {
  const storageKey = `wts-post-comments-${postId}`;

  function getSnapshot() {
    try {
      return localStorage.getItem(storageKey) ?? "[]";
    } catch {
      return "[]";
    }
  }

  const snapshot = useSyncExternalStore(
    subscribe,
    getSnapshot,
    getServerSnapshot
  );

  const comments = parseComments(snapshot);

  function addComment(text: string) {
    const content = text.trim();

    if (!content) return false;

    const updatedComments = [
      ...parseComments(getSnapshot()),
      content,
    ];

    try {
      localStorage.setItem(
        storageKey,
        JSON.stringify(updatedComments)
      );

      window.dispatchEvent(new Event(CHANGE_EVENT));

      return true;
    } catch {
      return false;
    }
  }

  return {
    comments,
    addComment,
  };
}

type CommentHistoryItem = {
  postId: string;
  content: string;
};

export function useCommentHistory(postIds: string[]) {
  function getHistorySnapshot() {
    try {
      const history = postIds.flatMap((postId) => {
        const storageKey = `wts-post-comments-${postId}`;

        const storedComments =
          localStorage.getItem(storageKey) ?? "[]";

        return parseComments(storedComments).map(
          (content) => ({
            postId,
            content,
          })
        );
      });

      return JSON.stringify(history);
    } catch {
      return "[]";
    }
  }

  const snapshot = useSyncExternalStore(
    subscribe,
    getHistorySnapshot,
    getServerSnapshot
  );

  const commentHistory: CommentHistoryItem[] =
    JSON.parse(snapshot);

  return { commentHistory };
}