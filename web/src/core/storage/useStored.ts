import { useMemo, useSyncExternalStore } from "react";

const subscribe = (cb: () => void) => {
  window.addEventListener("wts-storage", cb);
  return () => window.removeEventListener("wts-storage", cb);
};

export function useStored(key: string, fallback: string[]) {
  const raw = useSyncExternalStore(subscribe, () => localStorage.getItem(key), () => null);
  const value = useMemo<string[]>(() => (raw ? JSON.parse(raw) : fallback), [raw, fallback]);
  const save = (next: string[]) => {
    localStorage.setItem(key, JSON.stringify(next));
    window.dispatchEvent(new Event("wts-storage"));
  };
  return [value, save] as const;
}
