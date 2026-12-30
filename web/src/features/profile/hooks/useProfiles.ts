"use client";
import { useLocal } from "@/core/storage/useLocal";
import { CURRENT_USER_ID, profiles } from "../data/profiles";
import type { Profile } from "../domain/profile";

const none = null as Profile | null;

export function useProfiles() {
  const [edited, setEdited] = useLocal<Profile | null>("wts.profile", none);
  const all = profiles.map((p) => (p.id === CURRENT_USER_ID && edited ? edited : p));
  const me = all.find((p) => p.id === CURRENT_USER_ID)!;
  const byUsername = (u: string) => all.find((p) => p.username === u);
  const byId = (id: string) => all.find((p) => p.id === id);
  // tautan profil: milik sendiri selalu /me
  const hrefOf = (p?: Profile | null) => (p ? (p.id === CURRENT_USER_ID ? "/me" : `/u/${p.username}`) : null);
  const hrefByName = (name: string) => hrefOf(all.find((p) => p.name === name));
  return { all, me, byUsername, byId, hrefOf, hrefByName, save: (p: Profile) => setEdited(p) };
}
