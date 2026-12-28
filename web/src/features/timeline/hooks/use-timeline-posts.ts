"use client";

import { useSyncExternalStore } from "react";
import { posts } from "../data/posts";
import type { Post } from "../domain/post";
import {
  profiles,
  CURRENT_USER_ID,
} from "../../profile/data/profiles";
import { useProfiles } from "../../profile/hooks/use-profiles";

const STORAGE_KEY = "wts-created-posts";
const CHANGE_EVENT = "wts-posts-changed";

function getSnapshot() {
  try {
    return localStorage.getItem(STORAGE_KEY) ?? "[]";
  } catch {
    return "[]";
  }
}

function getServerSnapshot() {
  return "[]";
}

function subscribe(onChange: () => void) {
  window.addEventListener("storage", onChange);
  window.addEventListener(CHANGE_EVENT, onChange);

  return () => {
    window.removeEventListener("storage", onChange);
    window.removeEventListener(CHANGE_EVENT, onChange);
  };
}

function parsePosts(value: string): Post[] {
  try {
    const parsed = JSON.parse(value);
    return Array.isArray(parsed) ? parsed : [];
  } catch {
    return [];
  }
}

export function useTimelinePosts() {
  const { allProfiles } = useProfiles();

  const snapshot = useSyncExternalStore(
    subscribe,
    getSnapshot,
    getServerSnapshot
  );

  const createdPosts = parsePosts(snapshot).map((post) => ({
    ...post,
    authorId: post.authorId ?? CURRENT_USER_ID,
  }));

  const timelinePosts = [...createdPosts, ...posts].map(
    (post): Post => {
      const isAnonymous =
        post.isAnonymous ?? post.author.name === "Anonim";

      const originalProfile = profiles.find(
        (profile) => profile.name === post.author.name
      );

      const authorId =
        post.authorId ?? originalProfile?.id;

      const authorProfile = allProfiles.find(
        (profile) => profile.id === authorId
      );

      if (isAnonymous) {
        return {
          ...post,
          authorId,
          isAnonymous: true,
          author: {
            name: "Anonim",
            major: "",
            year: "",
            avatar: "",
          },
        };
      }

      if (authorProfile) {
        return {
          ...post,
          authorId,
          isAnonymous: false,
          author: {
            name: authorProfile.name,
            major: authorProfile.major,
            year: authorProfile.year,
            avatar: authorProfile.avatar,
          },
        };
      }

      return post;
    }
  );

  function addPost(post: Post) {
    const updatedPosts = [
      {
        ...post,
        authorId: post.authorId ?? CURRENT_USER_ID,
      },
      ...parsePosts(getSnapshot()),
    ];

    try {
      localStorage.setItem(
        STORAGE_KEY,
        JSON.stringify(updatedPosts)
      );

      window.dispatchEvent(new Event(CHANGE_EVENT));

      return true;
    } catch {
      return false;
    }
  }

  return {
    timelinePosts,
    addPost,
  };
}