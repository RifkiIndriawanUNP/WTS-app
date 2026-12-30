export type Offer = { price: number; time: string; place: string; status: "pending" | "accepted" | "rejected" | "countered"; reason?: string };
export type Msg = { id: number; from: "me" | "them" | "system"; at: string; text?: string; offer?: Offer };
export type Stage = "nego" | "agreed" | "otw" | "arrived" | "sold" | "cancelled";
export type Room = {
  id: string; productId: string; name: string; role: "Beli" | "Jual"; stage: Stage; unread: number; typing?: boolean;
  messages: Msg[]; departed: { me?: boolean; them?: boolean }; arrived: { me?: boolean; them?: boolean }; rating?: number;
};
