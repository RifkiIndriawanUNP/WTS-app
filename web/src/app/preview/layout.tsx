"use client";

import { Suspense, type ReactNode } from "react";
import Link from "next/link";
import { usePathname } from "next/navigation";

const menus = [
  { label: "Home", href: "/preview/timeline" },
  { label: "Market" },
  { label: "Chat" },
  { label: "Notifikasi" },
  { label: "Transaksi" },
  { label: "Saved", href: "/preview/saved" },
  { label: "Profile", href: "/preview/profile" },
  { label: "Pengaturan" },
];

function PreviewNavigation() {
  const pathname = usePathname();

  return (
    <nav
      aria-label="Navigasi utama"
      className="flex gap-2 overflow-x-auto bg-white p-2 shadow-sm lg:fixed lg:left-4 lg:top-1/2 lg:z-30 lg:w-24 lg:-translate-y-1/2 lg:flex-col lg:rounded-3xl lg:border lg:border-gray-200"
    >
      {menus.map((menu) => {
        const isActive =
          menu.href &&
          (pathname === menu.href ||
            pathname.startsWith(`${menu.href}/`));

        const className = `shrink-0 rounded-xl px-3 py-4 text-center text-xs font-semibold transition ${
          isActive
            ? "bg-blue-100 text-blue-600"
            : "text-gray-500 hover:bg-slate-100 hover:text-blue-600"
        }`;

        return menu.href ? (
          <Link
            key={menu.label}
            href={menu.href}
            aria-current={isActive ? "page" : undefined}
            className={className}
          >
            {menu.label}
          </Link>
        ) : (
          <button
            key={menu.label}
            type="button"
            onClick={() =>
              alert(
                `Fitur ${menu.label} sedang dikerjakan oleh anggota tim lain.`
              )
            }
            className={className}
          >
            {menu.label}
          </button>
        );
      })}
    </nav>
  );
}

export default function PreviewLayout({
  children,
}: {
  children: ReactNode;
}) {
  return (
    <div className="min-h-screen bg-slate-100 lg:pl-28">
      {/* Sidebar navigasi */}
      <Suspense fallback={null}>
        <PreviewNavigation />
      </Suspense>

      {/* Konten halaman */}
      {children}
    </div>
  );
}