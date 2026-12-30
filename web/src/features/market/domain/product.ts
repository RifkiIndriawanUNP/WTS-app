export type Product = {
  id: string;
  title: string;
  price: number;
  condition: "Baru" | "Second";
  type: "Dijual" | "Sewa";
  category: string;
  pickup: string;
  description: string;
  images: string[];
  likes: number;
  ageHours: number;
  rentUnit: string | null;
  defect: string | null;
  negotiable: boolean;
  status?: string | null;
  seller: { name: string; info: string };
};

export const formatRupiah = (n: number) => `Rp ${n.toLocaleString("id-ID")}`;
export const formatPrice = (p: Product) => formatRupiah(p.price) + (p.rentUnit ? ` /${p.rentUnit}` : "");
export const ago = (h: number) => (h < 1 ? "Baru saja" : h < 24 ? `${h} jam lalu` : `${Math.floor(h / 24)} hari lalu`);
