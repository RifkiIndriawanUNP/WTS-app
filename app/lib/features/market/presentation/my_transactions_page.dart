import 'package:wts/core/theme/dark_palette.dart';
import 'package:wts/shared/widgets/swipe_segmented.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:wts/shared/widgets/glass_sort_menu.dart';
import 'package:wts/shared/widgets/skeletons.dart';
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
import 'package:wts/features/chat/presentation/market_chat_header.dart';
import 'package:wts/features/chat/presentation/market_chat_providers.dart';
import 'package:wts/features/market/domain/product.dart';
import 'package:wts/features/market/presentation/market_providers.dart';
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

/// Nama tahap = nama status chat (marketStatusLabel).
final _stageLabels = [
  marketStatusLabel(MarketChatStatus.agreed),
  marketStatusLabel(MarketChatStatus.onTheWay),
  marketStatusLabel(MarketChatStatus.arrived),
  marketStatusLabel(MarketChatStatus.sold),
];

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

class _MyTransactionsPageState extends ConsumerState<MyTransactionsPage> {
  int _tab = 0;

  static const _groups = [_Group.ongoing, _Group.sold, _Group.cancelled];
  static const _labels = ['Berlangsung', 'Selesai', 'Dibatalkan'];

  /// Peran: 0 Semua, 1 Beli, 2 Jual.
  int _role = 0;
  final PageController _pager = PageController();

  @override
  void dispose() {
    _pager.dispose();
    super.dispose();
  }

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

    final mine =
        (chatsAsync.value ?? const <MarketChat>[])
            .where((c) => c.buyerId == me.id || c.sellerId == me.id)
            .toList()
          ..sort((a, b) => b.lastActivityAt.compareTo(a.lastActivityAt));

    /// Isi satu halaman peran (0 Semua, 1 Beli, 2 Jual).
    List<MarketChat> listFor(int role) => mine
        .where(
          (c) => switch (role) {
            1 => c.buyerId == me.id,
            2 => c.sellerId == me.id,
            _ => true,
          },
        )
        .where((c) => _groupOf(c.status) == _groups[_tab])
        .toList();

    return Scaffold(
      backgroundColor: MC.bg.surfaceTone,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            MarketTitleBar(
              title: 'Transaksi Saya',
              onBack: () => context.pop(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
              child: SwipeSegmented(
                listenable: _pager,
                position: () =>
                    _pager.hasClients && _pager.page != null ? _pager.page! : 0,
                labels: const ['Semua', 'Beli', 'Jual'],
                onChanged: (i) => _pager.animateToPage(
                  i,
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(30, 0, 24, 0),
              child: Row(
                children: [
                  Text(
                    '${listFor(_role).length} transaksi',
                    style: mt(
                      size: 13,
                      weight: FontWeight.w500,
                      color: MC.slate.textTone,
                    ),
                  ),
                  const Spacer(),
                  Builder(
                    builder: (button) => InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () async {
                        final picked = await showGlassSortMenu<int>(
                          button,
                          values: const [0, 1, 2],
                          selected: _tab,
                          labelOf: (i) => _labels[i],
                          accent: MC.orangeDeep.textTone,
                        );
                        if (picked != null && mounted) {
                          setState(() => _tab = picked);
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _labels[_tab],
                              style: mt(
                                size: 13,
                                weight: FontWeight.w600,
                                color: MC.ink.textTone,
                              ),
                            ),
                            const SizedBox(width: 2),
                            AppIcon(
                              FeatureIcons.chevronDown,
                              size: 20,
                              color: MC.ink.textTone,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pager,
                itemCount: 3,
                // Bisa digeser juga dengan mouse (web/desktop).
                scrollBehavior: ScrollConfiguration.of(context)
                    .copyWith(dragDevices: PointerDeviceKind.values.toSet()),
                onPageChanged: (i) => setState(() => _role = i),
                itemBuilder: (context, role) =>
                    chatsAsync.isLoading && mine.isEmpty
                    ? Skeleton.list()
                    : listFor(role).isEmpty
                    ? const EmptyState(
                        icon: FeatureIcons.bag,
                        mascot: EmptyMascots.noTransactions,
                        title: 'Belum ada transaksi',
                        message:
                            'Transaksi dari chat market akan muncul di sini.',
                      )
                    : ListView(
                        key: PageStorageKey('trx_$role'),
                        padding: EdgeInsets.fromLTRB(16, 16, 16, 24 + bottom),
                        children: [
                          for (final c in listFor(role))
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
            background: Color(0xFFEFF6FF).surfaceTone,
            color: MC.blue.textTone,
            onTap: onOpen,
          ),
        ),
      );
      actions.add(const SizedBox(width: 10));
      actions.add(
        Expanded(
          child: _SoftButton(
            label: 'Batalkan',
            background: Colors.white.surfaceTone,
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
            background: Color(0xFFEFF2F8).surfaceTone,
            color: AppColors.ink.textTone,
            onTap: onOpen,
          ),
        ),
      );
      // Aturan sama dengan ruang chat: tiap pihak menandai berangkat / sampai
      // sendiri; hanya penjual yang bisa menandai terjual.
      Widget? primary;
      final iDeparted = c.departed.containsKey(me.id);
      final iArrived = c.arrived.containsKey(me.id);
      // Tombol "Berangkat" baru aktif 3 jam sebelum waktu temu (aturan chat).
      final opensAt = c.departOpensAt;
      final canDepart = c.canDepart;
      if (!iDeparted &&
          !iArrived &&
          (c.status == MarketChatStatus.agreed ||
              c.status == MarketChatStatus.onTheWay)) {
        primary = canDepart
            ? _SoftButton(
                label: 'Update Status COD',
                background: MC.blue.surfaceTone,
                color: Colors.white,
                onTap: () => _confirmThen(
                  context,
                  'Saya berangkat?',
                  'Pihak lain akan diberi tahu bahwa kamu sudah berangkat.',
                  onDeparted,
                ),
              )
            : _SoftButton(
                label: 'Berangkat aktif ${slotLabel(opensAt!)}',
                background: Color(0xFFE5E9F0).surfaceTone,
                color: MC.slate.textTone,
                onTap: onOpen,
              );
      } else if (!iArrived) {
        primary = _SoftButton(
          label: 'Update Status COD',
          background: MC.blue.surfaceTone,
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
          background: MC.blue.surfaceTone,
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
            background: MC.blue.surfaceTone,
            color: Colors.white,
            onTap: onOpen,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.surfaceTone,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Color(0xFFEEF0F4).lineTone),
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
                      : ProductMedia(
                          product: product!,
                          circle: 30,
                          iconSize: 20,
                        ),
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
                        color: AppColors.ink.textTone,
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
                        color: MC.slate.textTone,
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
                              color: MC.orange.textTone,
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
          const SizedBox(height: 6),
          _Stepper(chat: c, ended: ended),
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
      color: background.surfaceTone,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: border == null
            ? BorderSide.none
            : BorderSide(color: border!.lineTone),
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
      color: Color(0xFFEEF3FE).surfaceTone,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            children: [
              AppIcon(icon, size: 19, color: MC.blue.textTone),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: mt(
                    size: 12.5,
                    weight: FontWeight.w600,
                    color: AppColors.ink.textTone,
                  ),
                ),
              ),
              AppIcon(
                FeatureIcons.chevronRight,
                size: 20,
                color: MC.slate.textTone,
              ),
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

/// Stepper 4 tahap bermaskot (sama dengan yang di ruang chat market).
class _Stepper extends StatelessWidget {
  const _Stepper({required this.chat, required this.ended});

  final MarketChat chat;
  final bool ended;

  @override
  Widget build(BuildContext context) {
    final stage = DealStage.of(chat);
    // Transaksi batal/ditutup tanpa terjual: semua maskot abu-abu.
    final cancelled = ended && chat.soldAt == null;
    final active = chat.status == MarketChatStatus.negotiating
        ? AppColors.warning
        : MC.blue;
    return StageStepper(
      fractions: cancelled ? const <double>[0, 0, 0, 0] : stage.fractions,
      label: (i) => Text(
        _stageLabels[i],
        style: mt(
          size: 11.5,
          weight: !cancelled && i == stage.current
              ? FontWeight.w700
              : FontWeight.w500,
          color: !cancelled && i <= stage.current ? active : MC.slateLight,
        ),
      ),
    );
  }
}
