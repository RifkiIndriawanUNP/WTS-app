"use client";
import { useCallback, useMemo, useSyncExternalStore } from "react";

const EVT = "wts-local";
const subscribe = (cb: () => void) => {
  window.addEventListener(EVT, cb);
  window.addEventListener("storage", cb);
  return () => { window.removeEventListener(EVT, cb); window.removeEventListener("storage", cb); };
};

// State JSON yang tersimpan di localStorage dan sinkron antar komponen. `fallback` harus konstanta modul.
export function useLocal<T>(key: string, fallback: T) {
  const raw = useSyncExternalStore(subscribe, () => { try { return localStorage.getItem(key); } catch { return null; } }, () => null);
  const value = useMemo<T>(() => { try { return raw === null ? fallback : (JSON.parse(raw) as T); } catch { return fallback; } }, [raw, fallback]);
  const set = useCallback((next: T | ((prev: T) => T)) => {
    let current = fallback;
    try { const r = localStorage.getItem(key); if (r !== null) current = JSON.parse(r) as T; } catch {}
    const v = typeof next === "function" ? (next as (p: T) => T)(current) : next;
    try { localStorage.setItem(key, JSON.stringify(v)); } catch {}
    window.dispatchEvent(new Event(EVT));
  }, [key, fallback]);
  return [value, set] as const;
}
