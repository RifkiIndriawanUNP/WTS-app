import { formatPrice, type Product } from "../domain/product";

type Props = { product: Product; query: string; liked: boolean; onLike: () => void; onOpen: () => void };

function highlight(text: string, query: string) {
  const q = query.trim().toLowerCase();
  const i = q ? text.toLowerCase().indexOf(q) : -1;
  if (i < 0) return text;
  return (
    <>
      {text.slice(0, i)}
      <span className="text-blue-600">{text.slice(i, i + q.length)}</span>
      {text.slice(i + q.length)}
    </>
  );
}

export function ProductCard({ product: p, query, liked, onLike, onOpen }: Props) {
  return (
    <article className="relative overflow-hidden glass flex h-full flex-col rounded-2xl transition-shadow hover:shadow-lg hover:shadow-blue-200">
      <button onClick={onOpen} className="block w-full text-left">
        <div className="relative aspect-square">
          <img src={p.images[0]} alt={p.title} loading="lazy" className="absolute inset-0 size-full object-cover" />
          {p.status && <span className="absolute left-2 top-2 rounded-full bg-amber-100 px-2 py-0.5 text-sm font-semibold text-amber-700">{p.status}</span>}
          <span className="absolute bottom-2 left-2 rounded-full bg-white/90 px-2.5 py-1 text-xs font-medium">
            {p.condition} <span className="text-slate-300">|</span> <span className="text-emerald-500">{p.type}</span>
          </span>
        </div>
        <div className="p-3">
          <h3 className="line-clamp-2 h-10 text-sm font-semibold leading-5">{highlight(p.title, query)}</h3>
          <p className="mt-2 truncate text-base font-bold text-orange-600">{formatPrice(p)}</p>
        </div>
      </button>
      <button
        onClick={onLike}
        aria-label={liked ? "Hapus dari favorit" : "Simpan ke favorit"}
        aria-pressed={liked}
        className={`absolute right-3 top-3 grid size-8 place-items-center rounded-full bg-white/90 text-lg ${liked ? "text-red-500" : "text-slate-600"}`}
      >
        {liked ? "♥" : "♡"}
      </button>
    </article>
  );
}
