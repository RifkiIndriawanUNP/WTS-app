import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wts/core/session/session.dart';
import 'package:wts/features/chat/domain/chat_models.dart';
import 'package:wts/features/chat/domain/market_chat.dart';
import 'package:wts/features/chat/presentation/chat_ui.dart';
import 'package:wts/features/chat/presentation/market_chat_providers.dart';
import 'package:wts/features/market/domain/product.dart';
import 'package:wts/features/market/presentation/market_providers.dart';
import 'package:wts/shared/models/app_user.dart';
import 'package:wts/shared/widgets/soft_ui.dart';
import 'package:wts/core/l10n/tr_text.dart';

/// "Chat Pembeli": semua chat pembeli untuk satu produk milik penjual.
/// Urutan: yang perlu dijawab dulu, lalu yang terbaru.
class BuyerChatsPage extends ConsumerStatefulWidget {
  const BuyerChatsPage({super.key, required this.productId});

  final String productId;

  @override
  ConsumerState<BuyerChatsPage> createState() => _BuyerChatsPageState();
}

class _BuyerChatsPageState extends ConsumerState<BuyerChatsPage> {
  /// 0 Semua, 1 Tawaran, 2 Belum dibaca.
  int _filter = 0;

  static bool _hasOffer(MarketChat c) => c.pendingOffer != null;

  /// Perlu dijawab penjual: ada tawaran aktif dari pembeli.
  static bool _needsReply(MarketChat c, String me) {
    final o = c.pendingOffer;
    return o != null && o.fromUser != me;
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentUserProvider).id;
    final product = ref.watch(productByIdProvider(widget.productId)).value;
    final all = ref.watch(marketChatsProvider).value ?? const <MarketChat>[];
    final mine = all
        .where(
          (c) =>
              c.productId == widget.productId &&
              c.sellerId == me &&
              c.status != MarketChatStatus.cancelled &&
              c.status != MarketChatStatus.closed,
        )
        .toList();

    final offers = mine.where(_hasOffer).length;
    final unread = mine.where((c) => c.unread > 0).length;

    var list = mine.where((c) {
      switch (_filter) {
        case 1:
          return _hasOffer(c);
        case 2:
          return c.unread > 0;
        default:
          return true;
      }
    }).toList();
    list.sort((a, b) {
      final ra = _needsReply(a, me) ? 0 : 1;
      final rb = _needsReply(b, me) ? 0 : 1;
      if (ra != rb) return ra - rb;
      return b.lastActivityAt.compareTo(a.lastActivityAt);
    });

    final chips = [
      ('Semua', mine.length),
      ('Tawaran', offers),
      ('Belum dibaca', unread),
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            MarketTitleBar(
              title: 'Chat Pembeli',
              onBack: () => context.pop(),
            ),
            const SizedBox(height: 10),
            if (product != null) _ProductSummary(product: product),
            const SizedBox(height: 14),
            Row(
              children: [
                for (var i = 0; i < chips.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(
                    child: _FilterChip(
                      label: chips[i].$1,
                      count: chips[i].$2,
                      selected: _filter == i,
                      onTap: () => setState(() => _filter = i),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            const Text(
              'Urutan: perlu dijawab dulu, lalu terbaru',
              style: TextStyle(fontSize: 13, color: MC.slate),
            ),
            const SizedBox(height: 10),
            if (list.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 36),
                child: Center(
                  child: Text(
                    'Belum ada chat pada kategori ini.',
                    style: TextStyle(fontSize: 13.5, color: MC.slate),
                  ),
                ),
              )
            else
              for (final c in list)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _BuyerCard(
                    chat: c,
                    me: me,
                    highlight: _needsReply(c, me),
                    onTap: () => context.push('/chat/market/${c.id}'),
                  ),
                ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF4F6FA),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: MC.line),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded, size: 20, color: MC.slate),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Hanya satu pembeli yang bisa mencapai kesepakatan 2/2. '
                      'Setelah itu produk berstatus Dipesan.',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: MC.slate,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductSummary extends StatelessWidget {
  const _ProductSummary({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final sold = product.status != ProductStatus.available;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F6FA),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: MC.line),
      ),
      child: Row(
        children: [
          ProductMedia(product: product, circle: 62, iconSize: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: MC.ink,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  product.price == 0 ? 'Gratis' : chatRp(product.price),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: MC.orangeDeep,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: sold ? const Color(0xFFE8EDF5) : MC.peach,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              sold ? product.statusLabel : 'Dijual',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: sold ? MC.slate : const Color(0xFF9A3412),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: selected ? MC.blue : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: selected ? null : Border.all(color: MC.line),
          boxShadow: selected
              ? null
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        alignment: Alignment.center,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : MC.text,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                constraints: const BoxConstraints(minWidth: 22),
                height: 22,
                padding: const EdgeInsets.symmetric(horizontal: 6),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? Colors.white : const Color(0xFFEEF2F7),
                  shape: BoxShape.rectangle,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? MC.blue : MC.slate,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BuyerCard extends StatelessWidget {
  const _BuyerCard({
    required this.chat,
    required this.me,
    required this.highlight,
    required this.onTap,
  });

  final MarketChat chat;
  final String me;
  final bool highlight;
  final VoidCallback onTap;

  String _preview() {
    final o = chat.pendingOffer;
    if (o != null) {
      return 'Tawaran ${chatRp(o.price)}'
          '${o.place != null ? ', COD ${o.place}' : ''}';
    }
    final m = chat.lastMessage;
    if (m == null) return 'Belum ada pesan';
    if (m.body != null && m.body!.isNotEmpty) return m.body!;
    switch (m.type) {
      case MessageType.image:
        return 'Foto';
      case MessageType.location:
        return 'Lokasi';
      default:
        return 'Pesan';
    }
  }

  @override
  Widget build(BuildContext context) {
    final buyer = userById(chat.buyerId);
    final unread = chat.unread;
    final offer = chat.pendingOffer;
    final tags = <(String, Color, Color)>[];
    if (offer != null) {
      tags.add((
        'Tawaran ${chatRp(offer.price)}',
        const Color(0xFFFDE1CD),
        const Color(0xFF9A3412),
      ));
      if (offer.fromUser != me) {
        tags.add((
          'Giliranmu',
          const Color(0xFFFDE8E8),
          const Color(0xFFB91C1C),
        ));
      }
    } else if (chat.isActiveDeal || chat.status == MarketChatStatus.sold) {
      tags.add(('Kesepakatan', const Color(0xFFDDF5E6), const Color(0xFF0F7B45)));
    } else if (chat.offers.isEmpty) {
      tags.add(('Pertanyaan', const Color(0xFFEEF2FF), MC.blue));
    } else {
      tags.add(('Negosiasi', const Color(0xFFEEF2F7), MC.slate));
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: highlight ? const Color(0xFFFFF0E8) : Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: highlight ? const Color(0xFFF8D3BC) : MC.line,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ChatAvatar(user: buyer, size: 46),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          buyer.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: MC.ink,
                          ),
                        ),
                      ),
                      Text(
                        chatListTime(chat.lastActivityAt),
                        style: const TextStyle(fontSize: 13, color: MC.slate),
                      ),
                      if (unread > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          constraints: const BoxConstraints(minWidth: 22),
                          height: 22,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: MC.blue,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Text(
                            '$unread',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (buyer.major != null && buyer.major!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        buyer.major!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, color: MC.slate),
                      ),
                    ),
                  const SizedBox(height: 6),
                  Text(
                    _preview(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: unread > 0 ? FontWeight.w800 : FontWeight.w500,
                      color: unread > 0 ? MC.ink : MC.text,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final t in tags)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: t.$2,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Text(
                            t.$1,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: t.$3,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
