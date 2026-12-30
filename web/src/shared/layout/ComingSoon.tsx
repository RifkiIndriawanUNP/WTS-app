import { AppShell } from "./AppShell";

export function ComingSoon({ name }: { name: string }) {
  return (
    <AppShell>
      <div className="glass mx-auto mt-24 max-w-sm rounded-3xl p-8 text-center">
        <h1 className="text-lg font-bold">{name} belum tersedia</h1>
        <p className="mt-2 text-sm text-slate-500">Fitur ini belum digarap. Buka Market untuk melihat yang sudah ada.</p>
      </div>
    </AppShell>
  );
}
