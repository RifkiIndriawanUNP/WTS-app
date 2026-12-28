"use client";

import { useSyncExternalStore } from "react";
import { profiles, CURRENT_USER_ID } from "../data/profiles";
import type { Profile } from "../domain/profile";

const STORAGE_KEY = "wts-current-profile";
const CHANGE_EVENT = "wts-profile-changed";

function getSnapshot() {
  try {
    return localStorage.getItem(STORAGE_KEY) ?? "null";
  } catch {
    return "null";
  }
}

function getServerSnapshot() {
  return "null";
}

function subscribe(onChange: () => void) {
  window.addEventListener("storage", onChange);
  window.addEventListener(CHANGE_EVENT, onChange);

  return () => {
    window.removeEventListener("storage", onChange);
    window.removeEventListener(CHANGE_EVENT, onChange);
  };
}

export function useProfiles() {
  const snapshot = useSyncExternalStore(
    subscribe,
    getSnapshot,
    getServerSnapshot
  );

  let updatedProfile: Profile | null = null;

  try {
    const parsed = JSON.parse(snapshot);

    if (parsed?.id === CURRENT_USER_ID) {
      updatedProfile = parsed;
    }
  } catch {
    updatedProfile = null;
  }

  const allProfiles = profiles.map((profile) =>
    profile.id === CURRENT_USER_ID && updatedProfile
      ? updatedProfile
      : profile
  );

  const currentProfile = allProfiles.find(
    (profile) => profile.id === CURRENT_USER_ID
  );

  function saveProfile(profile: Profile) {
    if (profile.id !== CURRENT_USER_ID) {
      return false;
    }

    try {
      localStorage.setItem(
        STORAGE_KEY,
        JSON.stringify(profile)
      );

      window.dispatchEvent(new Event(CHANGE_EVENT));

      return true;
    } catch {
      return false;
    }
  }

  return {
    allProfiles,
    currentProfile,
    saveProfile,
  };
}