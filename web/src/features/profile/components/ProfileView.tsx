"use client";
import Link from "next/link";
import { usePathname } from "next/navigation";
import { useState } from "react";
import { ProductCard, ProductDetail, useFavorites, useProducts } from "@/features/market";
import { PostCard } from "@/features/timeline/components/PostCard";
import { seedComments } from "@/features/timeline/data/comments";
import { usePosts, useUserComments } from "@/features/timeline/data/store";
import { Avatar } from "@/shared/layout/Avatar";
import { AppShell } from "@/shared/layout/AppShell";
import { timeAgo } from "@/features/timeline/domain/post";
import { useProfiles } from "../hooks/useProfiles";
import { EditProfileOverlay } from "./EditProfileOverlay";

export function ProfileView() {
  const segs = usePathname().split("/");
  const { all, me, byUsername, save } = useProfiles();
  const profile = segs[1] === "u" ? byUsername(segs[2]) : me;
  const posts = usePosts();
  const products = useProducts();
  const { favorites, toggle } = useFavorites();
  const { list: myComments } = useUserComments();
  const [tab, setTab] = useState<"Postingan" | "Market">("Postingan");
  const [editing, setEditing] = useState(false);
  const [open, setOpen] = useState<string | null>(null);
  const [notice, setNotice] = useState("");
  const say = (t: string) => { setNotice(t); setTimeout(() => setNotice(""), 2500); };

  if (!profile)
    return <AppShell><p className="glass mx-auto mt-24 max-w-sm rounded-3xl p-8 text-center font-semibold">Pengguna tidak ditemukan.</p></AppShell>;

  const own = profile.id === me.id;
  const theirPosts = posts.filter((p) => p.author === profile.username && (own || !p.anonymous));
  const theirProducts = products.filter((p) => p.seller.name === profile.name || (own && p.id.startsWith("u")));
  const comments = [
    ...seedComments.filter((c) => c.author === profile.username && !c.deleted).map((c) => ({ id: c.id, post: c.post, body: c.body, age: c.minutes })),
    ...(own ? myComments.map((c) => ({ id: c.id, post: c.post, body: c.body, age: (Date.now() - c.at) / 60000 })) : []),
  ];
  const selected = products.find((p) => p.id === open);
  const badge = profile.role === "admin" ? "Admin" : profile.role === "moderator" ? "Moderator" : profile.official ? "Akun resmi" : "Mahasiswa terverifikasi";

  return (
    <AppShell>
      <div className="mx-auto max-w-[900px] px-4 py-4">
        <div className="glass overflow-hidden rounded-3xl">
          <div className="h-40 bg-gradient-to-br from-blue-300 via-indigo-300 to-purple-200 sm:h-52" />
          <div className="flex flex-wrap items-start gap-5 p-6">
            <div className="-mt-16 rounded-full border-4 border-white"><Avatar name={profile.name} src={profile.avatar} size={112} /></div>
            <div className="min-w-0 flex-1">
              <h1 className="text-[28px] font-bold leading-9">{profile.name}</h1>
              <p className="text-sm text-slate-500">@{profile.username}{profile.major && ` · ${profile.major} ’${profile.year}`}</p>
              <span className="mt-2 inline-block rounded-full bg-blue-100 px-3 py-1 text-xs font-bold text-blue-700">✓ {badge}</span>
              {profile.bio && <p className="mt-3 max-w-xl break-words text-base leading-6">{profile.bio}</p>}
              <p className="mt-3 text-sm text-slate-500">{theirPosts.length} postingan · {theirProducts.length} barang</p>
            </div>
            <div className="flex gap-2">
              <button onClick={() => { navigator.clipboard?.writeText(`${location.origin}${own ? "/me" : `/u/${profile.username}`}`); say("Tautan profil disalin."); }} aria-label="Bagikan profil" className="glass-btn size-11 rounded-full">⤴</button>
              {own ? <button onClick={() => setEditing(true)} className="glass-btn rounded-full px-5 text-sm font-semibold">Edit profil</button>
                : <button onClick={() => say("Chat pribadi belum tersedia. Fitur ini belum digarap.")} className="glass-btn glass-on rounded-full px-6 text-sm font-semibold">Chat</button>}
            </div>
          </div>
        </div>

        <div className="glass mt-4 grid grid-cols-2 gap-1 rounded-full p-1.5 sm:max-w-xs">
          {(["Postingan", "Market"] as const).map((t) => <button key={t} onClick={() => setTab(t)} aria-pressed={tab === t} className={`rounded-full py-2 text-sm font-bold ${tab === t ? "glass-on glass-btn" : ""}`}>{t}</button>)}
        </div>

        <div className="mt-4 grid items-start gap-4 md:grid-cols-[300px_1fr]">
          <section className="glass rounded-3xl p-5">
            <h2 className="text-lg font-bold">Komentar</h2>
            {comments.length === 0 ? <p className="py-6 text-center text-sm text-slate-500">Belum ada komentar{own ? ". Riwayat komentarmu akan tampil di sini." : "."}</p> : (
              <ul className="mt-2 max-h-[420px] overflow-y-auto">
                {comments.map((c) => (
                  <li key={c.id} className="border-b border-slate-200/70 py-3 last:border-0">
                    <Link href={`/post/${c.post}`} className="block"><span className="line-clamp-3 text-sm">{c.body}</span><span className="text-xs text-slate-500">{timeAgo(c.age)}</span></Link>
                  </li>
                ))}
              </ul>
            )}
          </section>
          <section className="flex flex-col gap-4">
            {tab === "Postingan" ? (
              theirPosts.length === 0 ? <p className="glass rounded-3xl p-10 text-center text-sm text-slate-500">Belum ada postingan.</p>
                : theirPosts.map((p) => <PostCard key={p.id} post={p} notify={say} />)
            ) : theirProducts.length === 0 ? <p className="glass rounded-3xl p-10 text-center text-sm text-slate-500">Belum ada barang.</p> : (
              <div className="grid grid-cols-2 gap-3 lg:grid-cols-3">
                {theirProducts.map((p) => <ProductCard key={p.id} product={p} query="" liked={favorites.includes(p.id)} onLike={() => toggle(p.id)} onOpen={() => setOpen(p.id)} />)}
              </div>
            )}
          </section>
        </div>
      </div>
      {selected && <ProductDetail key={selected.id} product={selected} liked={favorites.includes(selected.id)} onLike={() => toggle(selected.id)} onClose={() => setOpen(null)} />}
      {editing && <EditProfileOverlay profile={me} taken={all.filter((p) => p.id !== me.id).map((p) => p.username)} onSave={save} onClose={() => setEditing(false)} />}
      {notice && <p role="status" className="glass fixed bottom-24 left-1/2 z-[60] -translate-x-1/2 rounded-full px-5 py-2.5 text-sm font-semibold">{notice}</p>}
    </AppShell>
  );
}
