import 'package:flutter/material.dart' hide Text;
import 'package:wts/shared/widgets/app_icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wts/core/session/session.dart';
import 'package:wts/core/theme/app_colors.dart';
import 'package:wts/core/utils/format.dart';
import 'package:wts/core/utils/guard.dart';
import 'package:wts/features/chat/domain/market_chat.dart';
import 'package:wts/features/chat/domain/market_chat_repository.dart';
import 'package:wts/features/chat/presentation/chat_ui.dart';
import 'package:wts/features/chat/presentation/market_chat_providers.dart';
import 'package:wts/features/market/domain/product.dart';
import 'package:wts/features/market/presentation/market_providers.dart';
import 'package:wts/features/market/presentation/transaction_progress.dart';
import 'package:wts/shared/widgets/soft_ui.dart';
import 'package:wts/shared/models/app_user.dart';
import 'package:wts/shared/widgets/common_widgets.dart';
import 'package:wts/shared/widgets/dialogs.dart';
import 'package:wts/core/l10n/tr_text.dart';

/// Halaman "Transaksi Saya" (ikon tas di beranda Market).
///
/// Sepenuhnya turunan dari chat market ([MarketChat]): status, peran
/// (Penjual/Pembeli), tawaran, harga sepakat, dan aksi COD memakai logika &
/// penamaan yang sama dengan tab Chat. Tidak ada data baru.
class MyTransactionsPage extends ConsumerStatefulWidget {
  const MyTransactionsPage({super.key});

  @override
  ConsumerState<MyTransactionsPage> createState() => _MyTransactionsPageState();
}

enum _Group { ongoing, sold, cancelled }

/// Jumlah transaksi COD yang masih berlangsung (kartu "Transaksi aktif" di
/// Profil). Turunan dari data chat market, jadi ikut berubah otomatis.
final activeTransactionCountProvider = Provider<int>((ref) {
  final me = ref.watch(currentUserProvider);
  final chats = ref.watch(marketChatsProvider).value ?? const <MarketChat>[];
  return chats
      .where((c) => c.buyerId == me.id || c.sellerId == me.id)
      .where((c) => _groupOf(c.status) == _Group.ongoing)
      .length;
});

_Group _groupOf(MarketChatStatus s) {
  switch (s) {
    case MarketChatStatus.negotiating:
    case MarketChatStatus.agreed:
    case MarketChatStatus.onTheWay:
    case MarketChatStatus.arrived:
      return _Group.ongoing;
    case MarketChatStatus.sold:
      return _Group.sold;
    case MarketChatStatus.cancelled:
    case MarketChatStatus.closed:
      return _Group.cancelled;
  }
}

/// Warna chip status (sama dengan daftar chat).
Color _statusColor(MarketChatStatus s) {
  switch (s) {
    case MarketChatStatus.negotiating:
      return AppColors.warning;
    case MarketChatStatus.agreed:
    case MarketChatStatus.onTheWay:
    case MarketChatStatus.arrived:
      return AppColors.primary;
    case MarketChatStatus.sold:
      return AppColors.success;
    case MarketChatStatus.cancelled:
    case MarketChatStatus.closed:
      return AppColors.muted;
  }
}

/// Banyaknya tahap COD yang sudah dilalui (0..4) untuk stepper.
int _reached(MarketChatStatus s) {
  switch (s) {
    case MarketChatStatus.negotiating:
      return 0;
    case MarketChatStatus.agreed:
      return 1;
    case MarketChatStatus.onTheWay:
      return 2;
    case MarketChatStatus.arrived:
      return 3;
    case MarketChatStatus.sold:
      return 4;
    case MarketChatStatus.cancelled:
    case MarketChatStatus.closed:
      return 0;
  }
}

class _MyTransactionsPageState extends ConsumerState<MyTransactionsPage> {
  int _tab = 0;

  static const _groups = [_Group.ongoing, _Group.sold, _Group.cancelled];
  static const _labels = ['Berlangsung', 'Selesai', 'Dibatalkan'];

  /// Peran: 0 Semua, 1 Beli, 2 Jual.
  int _role = 0;

  MarketChatRepository get _repo => ref.read(marketChatRepositoryProvider);

  Future<void> _cancel(MarketChat c) async {
    final reason = await pickReasonDialog(
      context,
      title: 'Batalkan transaksi?',
      reasons: const [
        'Tidak jadi membeli / menjual',
        'Harga tidak cocok',
        'Lawan bicara tidak responsif',
        'Barang tidak sesuai',
        'Lainnya',
      ],
    );
    if (reason == null || !mounted) return;
    await guarded(context, () => _repo.cancel(c.id, reason));
  }

  Future<void> _markSold(MarketChat c) async {
    final ok = await confirmDialog(
      context,
      title: 'Tandai terjual?',
      message: 'Pastikan barang sudah diserahkan dan pembayaran COD diterima.',
      confirmLabel: 'Tandai',
    );
    if (!ok || !mounted) return;
    await guarded(context, () => _repo.markSold(c.id));
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentUserProvider);
    final chatsAsync = ref.watch(marketChatsProvider);
    final products = ref.watch(productsProvider).value ?? const <Product>[];
    final bottom = MediaQuery.paddingOf(context).bottom;

    final all = (chatsAsync.value ?? const <MarketChat>[])
        .where((c) => c.buyerId == me.id || c.sellerId == me.id)
        .where((c) => switch (_role) {
              1 => c.buyerId == me.id,
              2 => c.sellerId == me.id,
              _ => true,
            })
        .toList()
      ..sort((a, b) => b.lastActivityAt.compareTo(a.lastActivityAt));
    int count(_Group g) => all.where((c) => _groupOf(c.status) == g).length;
    final list = all.where((c) => _groupOf(c.status) == _groups[_tab]).toList();

    return Scaffold(
      backgroundColor: MC.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            MarketTitleBar(title: 'Transaksi Saya', onBack: () => context.pop()),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
              child: PillSegmented(
                labels: const ['Semua', 'Beli', 'Jual'],
                index: _role,
                height: 44,
                onChanged: (i) => setState(() => _role = i),
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: softShadow(.05, 10),
              ),
              child: Row(
                children: [
                  for (var i = 0; i < _groups.length; i++)
                    Expanded(
                      child: _TabItem(
                        label: _labels[i],
                        count: count(_groups[i]),
                        selected: _tab == i,
                        onTap: () => setState(() => _tab = i),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: chatsAsync.isLoading && all.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : list.isEmpty
                      ? const EmptyState(
                          icon: FeatureIcons.bag,
                          mascot: EmptyMascots.noTransactions,
                          title: 'Belum ada transaksi',
                          message:
                              'Transaksi dari chat market akan muncul di sini.',
                        )
                      : ListView(
                          padding: EdgeInsets.fromLTRB(16, 16, 16, 24 + bottom),
                          children: [
                            for (final c in list)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 16),
                                child: _TransactionCard(
                                  chat: c,
                                  me: me,
                                  product: products
                                      .where((p) => p.id == c.productId)
                                      .firstOrNull,
                                  onOpen: () =>
                                      context.push('/chat/market/${c.id}'),
                                  onDeparted: () => guarded(
                                    context,
                                    () => _repo.setProgress(
                                      c.id,
                                      ChatProgress.departed,
                                    ),
                                  ),
                                  onArrived: () => guarded(
                                    context,
                                    () => _repo.setProgress(
                                      c.id,
                                      ChatProgress.arrived,
                                    ),
                                  ),
                                  onSold: () => _markSold(c),
                                  onCancel: () => _cancel(c),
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

class _TabItem extends StatelessWidget {
  const _TabItem({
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
    return InkWell(
      onTap: onTap,
      child: Container(
        height: 50,
        alignment: Alignment.center,
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: mt(
                      size: 13,
                      weight: selected ? FontWeight.w800 : FontWeight.w600,
                      color: selected ? AppColors.ink : MC.slateLight,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? const Color(0xFFDDE8FC)
                          : const Color(0xFFEEF1F6),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '$count',
                      style: mt(
                        size: 11,
                        weight: FontWeight.w700,
                        color: selected ? MC.blue : MC.slate,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              Positioned(
                left: 6,
                right: 6,
                bottom: 0,
                child: Container(
                  height: 3,
                  decoration: BoxDecoration(
                    color: MC.blue,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TransactionCard extends StatelessWidget {
  const _TransactionCard({
    required this.chat,
    required this.me,
    required this.product,
    required this.onOpen,
    required this.onDeparted,
    required this.onArrived,
    required this.onSold,
    required this.onCancel,
  });

  final MarketChat chat;
  final AppUser me;
  final Product? product;
  final VoidCallback onOpen;
  final VoidCallback onDeparted;
  final VoidCallback onArrived;
  final VoidCallback onSold;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final c = chat;
    final isSeller = c.sellerId == me.id;
    final other = userById(c.otherId(me.id));
    final price = c.agreedPrice ?? product?.price ?? 0;
    final statusColor = _statusColor(c.status);
    final negotiating = c.status == MarketChatStatus.negotiating;
    final ended = c.isReadOnly;
    final offer = c.pendingOffer;

    // Aksi sesuai status & peran (aturan sama dengan ruang chat market).
    final actions = <Widget>[];
    if (negotiating) {
      actions.add(
        Expanded(
          flex: 3,
          child: _SoftButton(
            label: offer != null ? 'Lihat Tawaran' : 'Buka Chat',
            background: const Color(0xFFEFF6FF),
            color: MC.blue,
            onTap: onOpen,
          ),
        ),
      );
      actions.add(const SizedBox(width: 10));
      actions.add(
        Expanded(
          child: _SoftButton(
            label: 'Batalkan',
            background: Colors.white,
            color: AppColors.danger,
            border: const Color(0xFFF5B5B5),
            onTap: onCancel,
          ),
        ),
      );
    } else if (c.isActiveDeal) {
      actions.add(
        Expanded(
          child: _SoftButton(
            label: 'Chat ${firstName(other)}',
            background: const Color(0xFFEFF2F8),
            color: AppColors.ink,
            onTap: onOpen,
          ),
        ),
      );
      // Aturan sama dengan ruang chat: tiap pihak menandai berangkat / sampai
      // sendiri; hanya penjual yang bisa menandai terjual.
      Widget? primary;
      final iDeparted = c.departed.containsKey(me.id);
      final iArrived = c.arrived.containsKey(me.id);
      // Tombol "Berangkat" baru aktif 1 jam sebelum waktu temu (aturan chat).
      final opensAt = c.meetAt?.subtract(const Duration(hours: 1));
      final canDepart = opensAt == null || !DateTime.now().isBefore(opensAt);
      if (!iDeparted &&
          !iArrived &&
          (c.status == MarketChatStatus.agreed ||
              c.status == MarketChatStatus.onTheWay)) {
        primary = canDepart
            ? _SoftButton(
                label: 'Update Status COD',
                background: MC.blue,
                color: Colors.white,
                onTap: () => _confirmThen(
                  context,
                  'Saya berangkat?',
                  'Pihak lain akan diberi tahu bahwa kamu sudah berangkat.',
                  onDeparted,
                ),
              )
            : _SoftButton(
                label: 'Berangkat aktif ${slotLabel(opensAt)}',
                background: const Color(0xFFE5E9F0),
                color: MC.slate,
                onTap: onOpen,
              );
      } else if (!iArrived) {
        primary = _SoftButton(
          label: 'Update Status COD',
          background: MC.blue,
          color: Colors.white,
          onTap: () => _confirmThen(
            context,
            'Saya sudah sampai?',
            'Pihak lain akan diberi tahu bahwa kamu sudah di titik temu.',
            onArrived,
          ),
        );
      } else if (isSeller) {
        primary = _SoftButton(
          label: 'Update Status COD',
          background: MC.blue,
          color: Colors.white,
          onTap: onSold,
        );
      }
      if (primary != null) {
        actions.add(const SizedBox(width: 10));
        actions.add(Expanded(child: primary));
      }
    } else if (c.status == MarketChatStatus.sold && !c.ratedByMe) {
      actions.add(
        Expanded(
          child: _SoftButton(
            label: 'Beri penilaian',
            background: MC.blue,
            color: Colors.white,
            onTap: onOpen,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEEF0F4)),
        boxShadow: softShadow(.05, 14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: product == null
                      ? const PeachPlaceholder(circle: 30, iconSize: 20)
                      : ProductMedia(product: product!, circle: 30, iconSize: 20),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product?.title ?? 'Produk',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: mt(
                        size: 14,
                        weight: FontWeight.w800,
                        color: AppColors.ink,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${isSeller ? 'Jual' : 'Beli'} · ${other.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: mt(
                        size: 12,
                        weight: FontWeight.w500,
                        color: MC.slate,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            formatRp(price),
                            style: mt(
                              size: 14,
                              weight: FontWeight.w800,
                              color: MC.orange,
                            ),
                          ),
                        ),
                        ToneStatusPill(
                          label: _txStatusLabel(c),
                          color: statusColor,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TxProgressStrip(
            reached: _reached(c.status),
            isSeller: isSeller,
            cancelled: ended && c.status != MarketChatStatus.sold,
            hadAgreement: c.meetAt != null || c.agreedPrice != null,
          ),
          const SizedBox(height: 14),
          _InfoBar(chat: c, product: product, onTap: onOpen),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(children: actions),
          ],
        ],
      ),
    );
  }
}

class _SoftButton extends StatelessWidget {
  const _SoftButton({
    required this.label,
    required this.background,
    required this.color,
    required this.onTap,
    this.border,
  });

  final String label;
  final Color background;
  final Color color;
  final Color? border;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: border == null ? BorderSide.none : BorderSide(color: border!),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: SizedBox(
          height: 40,
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: mt(size: 13, weight: FontWeight.w700, color: color),
            ),
          ),
        ),
      ),
    );
  }
}

/// Bar info: tawaran aktif (berlaku s.d.), titik COD, atau waktu akhir.
class _InfoBar extends StatelessWidget {
  const _InfoBar({
    required this.chat,
    required this.product,
    required this.onTap,
  });

  final MarketChat chat;
  final Product? product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = chat;
    final WtsIcon icon;
    final String text;
    switch (c.status) {
      case MarketChatStatus.negotiating:
        final o = c.pendingOffer;
        icon = FeatureIcons.clock;
        text = o == null
            ? 'Negosiasi berlangsung'
            : 'Kesepakatanmu berlaku ${remaining(o.expiresAt)}';
      case MarketChatStatus.agreed:
      case MarketChatStatus.onTheWay:
      case MarketChatStatus.arrived:
        icon = FeatureIcons.calendar;
        final at = c.meetAt;
        final place = c.place ?? product?.meetingPoint ?? '-';
        text = at == null
            ? 'Titik COD: $place'
            : '${dayShort(at)} · ${dotClock(at)} · $place';
      case MarketChatStatus.sold:
        icon = FeatureIcons.circleCheck;
        text = c.soldAt == null
            ? 'Produk terjual'
            : 'Terjual ${dateShort(c.soldAt!)}';
      case MarketChatStatus.cancelled:
        icon = FeatureIcons.circleX;
        text = c.cancelledAt == null
            ? 'Transaksi dibatalkan'
            : 'Dibatalkan ${dateShort(c.cancelledAt!)}';
      case MarketChatStatus.closed:
        icon = FeatureIcons.lock;
        text = 'Chat ditutup';
    }
    return Material(
      color: const Color(0xFFEEF3FE),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            children: [
              AppIcon(icon, size: 19, color: MC.blue),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: mt(
                    size: 12.5,
                    weight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
              ),
              const AppIcon(FeatureIcons.chevronRight, size: 20, color: MC.slate),
            ],
          ),
        ),
      ),
    );
  }
}

/// Label status di kartu (desain): Terjadwal, Menunggu jawaban, dst.
String _txStatusLabel(MarketChat c) {
  switch (c.status) {
    case MarketChatStatus.negotiating:
      return c.pendingOffer != null ? 'Menunggu jawaban' : 'Negosiasi';
    case MarketChatStatus.agreed:
      return 'Terjadwal';
    case MarketChatStatus.onTheWay:
      return 'Dalam perjalanan';
    case MarketChatStatus.arrived:
      return 'Sudah sampai';
    case MarketChatStatus.sold:
      return 'Selesai';
    case MarketChatStatus.cancelled:
      return 'Dibatalkan';
    case MarketChatStatus.closed:
      return 'Ditutup';
  }
}

Future<void> _confirmThen(
  BuildContext context,
  String title,
  String message,
  VoidCallback action,
) async {
  final ok = await confirmDialog(
    context,
    title: title,
    message: message,
    confirmLabel: 'Ya',
  );
  if (ok) action();
}
