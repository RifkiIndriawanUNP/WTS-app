import 'package:wts/shared/widgets/wts_back_button.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:wts/shared/widgets/app_icons.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wts/core/session/session.dart';
import 'package:wts/core/utils/format.dart';
import 'package:wts/core/utils/guard.dart';
import 'package:wts/features/chat/domain/market_chat.dart';
import 'package:wts/features/chat/presentation/market_chat_providers.dart';
import 'package:wts/features/market/domain/product.dart';
import 'package:wts/core/theme/app_colors.dart';
import 'package:wts/dummy/dummy_market.dart' show kDummyFavorites;
import 'package:wts/features/market/presentation/bid_sheet.dart';
import 'package:wts/features/market/presentation/market_providers.dart';
import 'package:wts/features/market/presentation/product_card.dart';
import 'package:wts/features/market/presentation/product_image_viewer.dart';
import 'package:wts/shared/widgets/soft_ui.dart';
import 'package:wts/features/moderation/domain/report.dart';
import 'package:wts/features/moderation/presentation/moderation_tools_flow.dart';
import 'package:wts/features/moderation/presentation/widgets/report_sheet.dart';
import 'package:wts/core/theme/home_ui.dart' show openAuthorProfile;
import 'package:wts/shared/models/app_user.dart';
import 'package:wts/shared/widgets/common_widgets.dart';
import 'package:wts/shared/widgets/dialogs.dart';
import 'package:wts/shared/widgets/wts_menu.dart';
import 'package:wts/core/l10n/tr_text.dart';

/// Tinggi galeri foto = 46% tinggi layar (hampir setengah layar).
const double _kHeroFraction = .33;

/// Ikon kategori (nama kategori = daftar asli [kProductCategories]).
WtsIcon _categoryIcon(String category) {
  switch (category) {
    case 'IoT':
      return FeatureIcons.memory;
    case 'Buku':
    case 'Buku/Modul':
      return FeatureIcons.fileText;
    case 'Alat Praktikum':
      return FeatureIcons.science;
    case 'Jas Lab':
    case 'Pakaian/Almamater':
      return FeatureIcons.clothes;
    case 'Laptop & Aksesoris':
      return FeatureIcons.laptop;
    case 'Elektronik':
      return FeatureIcons.plug;
    case 'Alat Tulis/Gambar':
      return FeatureIcons.draw;
    case 'Perlengkapan Kos':
    case 'Perabot':
    case 'Kos':
      return FeatureIcons.chair;
    case 'Jasa':
      return FeatureIcons.science;
    default:
      return FeatureIcons.gridDots;
  }
}

class ProductDetailPage extends ConsumerStatefulWidget {
  const ProductDetailPage({super.key, required this.productId});

  final String productId;

  @override
  ConsumerState<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends ConsumerState<ProductDetailPage> {
  int _imageIndex = 0;
  bool _busy = false;
  bool _descExpanded = false;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _chatSeller(Product p, {bool withOffer = false}) async {
    int? bid;
    if (withOffer) {
      // Sheet "Tawar harga": hanya harga. Waktu & tempat COD disepakati di chat.
      bid = await showBidSheet(context, p);
      if (bid == null || !mounted) return;
    }
    await _run(() async {
      final repo = ref.read(marketChatRepositoryProvider);
      final chatId = await guarded(context, () async {
        final id = await repo.openChat(p.id);
        if (bid != null) {
          await repo.sendOffer(id, bid);
        }
        return id;
      });
      if (chatId != null && mounted) context.push('/chat/market/$chatId');
    });
  }

  Future<void> _markSold(Product p) async {
    final ok = await confirmDialog(
      context,
      title: p.isRent ? 'Tandai disewa?' : 'Tandai terjual?',
      message:
          'Produk ditandai ${p.isRent ? 'disewa' : 'terjual'} di luar WTS. '
          'Untuk transaksi lewat chat, gunakan tombol "Tandai terjual" di chat.',
      confirmLabel: 'Tandai',
    );
    if (!ok || !mounted) return;
    await guarded(
      context,
      () => ref
          .read(marketRepositoryProvider)
          .setStatus(p.id, ProductStatus.sold),
    );
  }

  Future<void> _extend(Product p) async {
    final done = await guarded(context, () async {
      await ref.read(marketRepositoryProvider).extendProduct(p.id);
      return true;
    });
    if (done == true && mounted) {
      showSnack(context, 'Masa tayang diperpanjang 30 hari.');
    }
  }

  Future<void> _delete(Product p) async {
    final ok = await confirmDialog(
      context,
      title: 'Hapus produk?',
      message: 'Produk akan dihapus dan chat terkait ditutup.',
      confirmLabel: 'Hapus',
      destructive: true,
    );
    if (!ok || !mounted) return;
    final done = await guarded(context, () async {
      await ref.read(marketRepositoryProvider).deleteProduct(p.id);
      return true;
    });
    if (done == true && mounted) {
      context.pop();
      showSnack(context, 'Produk dihapus.');
    }
  }

  Future<void> _report(Product p) async {
    final sent = await showReportSheet(
      context,
      target: ReportTarget.product,
      targetId: p.id,
    );
    if (sent && mounted) showReportSentSnack(context);
  }

  /// Moderator/admin: takedown barang, peringatan, bisukan, atau blokir penjual.
  Future<void> _moderate(Product p) async {
    final seller = userById(p.sellerId);
    final removed = await showContentModerationTools(
      context,
      ref,
      target: ReportTarget.product,
      targetId: p.id,
      authorUsername: seller.username,
      contentLabel: 'barang',
    );
    if (removed && mounted) {
      context.pop();
    }
  }

  Future<void> _copyLink(Product p) async {
    await Clipboard.setData(ClipboardData(text: 'wts://product/${p.id}'));
    if (mounted) showSnack(context, 'Tautan produk disalin.');
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(productByIdProvider(widget.productId));
    final me = ref.watch(currentUserProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) =>
            ErrorState(onRetry: () => ref.invalidate(productsProvider)),
        data: (p) {
          if (p == null) {
            return SafeArea(
              child: Column(
                children: [
                  MarketTitleBar(
                    title: 'Detail barang',
                    onBack: () => context.pop(),
                  ),
                  Expanded(
                    child: EmptyState(
                      mascot: EmptyMascots.product,
                      title: 'Produk Tidak Ditemukan',
                      message:
                          'Produk yang kamu cari mungkin sudah tidak tersedia',
                      actionLabel: 'Kembali ke market',
                      onAction: () => context.go('/market'),
                    ),
                  ),
                ],
              ),
            );
          }
          return _content(p, me);
        },
      ),
    );
  }

  /// Buka pencarian dengan filter terkait (hasil langsung tampil + indikator).
  void _searchWith(MarketFilter filter) =>
      context.push('/market/search', extra: filter);

  Widget _content(Product p, AppUser me) {
    final seller = userById(p.sellerId);
    final isMine = p.sellerId == me.id;
    final top = MediaQuery.paddingOf(context).top;
    final heroHeight = MediaQuery.sizeOf(context).height * _kHeroFraction;
    final total = p.photoBytesList.isNotEmpty
        ? p.photoBytesList.length
        : (p.imageUrls.isNotEmpty ? p.imageUrls.length : p.imageCount);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              SizedBox(
                height: heroHeight,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    PageView.builder(
                      itemCount: total,
                      onPageChanged: (i) => setState(() => _imageIndex = i),
                      itemBuilder: (context, i) => GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => showProductImageViewer(
                          context,
                          product: p,
                          initialIndex: i,
                          total: total,
                        ),
                        child: Hero(
                          tag: productPhotoHeroTag(p.id, i),
                          child: ProductMedia(
                            product: p,
                            index: i,
                            circle: 96,
                            iconSize: 40,
                          ),
                        ),
                      ),
                    ),
                    // Scrim tipis di atas foto agar tombol tetap terbaca.
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 0,
                      height: 104,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                const Color(0xFF0F172A).withValues(alpha: .16),
                                const Color(0xFF0F172A).withValues(alpha: 0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 14,
                      right: 14,
                      top: top + 10,
                      child: Row(
                        children: [
                          WtsBackButton(
                            fill: Colors.white.withValues(alpha: .92),
                            onTap: () => context.pop(),
                          ),
                          const Spacer(),
                          _MoreMenu(
                            isMine: isMine,
                            onCopy: () => _copyLink(p),
                            onReport: () => _report(p),
                            onDelete: () => _delete(p),
                            onModerate: !isMine && ref.watch(isModeratorProvider)
                                ? () => _moderate(p)
                                : null,
                          ),
                        ],
                      ),
                    ),
                    if (total > 1)
                      Positioned(
                        right: 16,
                        bottom: 34,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: .5),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${_imageIndex + 1}/$total',
                            style: mt(
                              size: 12,
                              weight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Transform.translate(
                offset: const Offset(0, -24),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(22, 22, 22, 0),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!isMine) Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFEBD9),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              p.kindLabel.toUpperCase(),
                              style: mt(
                                size: 11,
                                weight: FontWeight.w800,
                                color: MC.orangeDeep,
                              ),
                            ),
                          ),
                          if (p.status != ProductStatus.available) ...[
                            const SizedBox(width: 8),
                            ToneStatusPill(
                              label: p.statusLabel,
                              color: productStatusColor(p.status),
                            ),
                          ],
                          const SizedBox(width: 10),
                          Text(
                            timeAgo(p.createdAt),
                            style: mt(
                              size: 12,
                              weight: FontWeight.w500,
                              color: MC.slate,
                            ),
                          ),
                          const Spacer(),
                          _SaveChip(product: p),
                        ],
                      ),
                      if (!isMine) const SizedBox(height: 10),
                      Text(
                        p.title,
                        style: mt(
                          size: 20,
                          weight: FontWeight.w800,
                          color: AppColors.ink,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        p.priceLabel,
                        style: mt(
                          size: 24,
                          weight: FontWeight.w800,
                          color: MC.orangeDeep,
                        ),
                      ),
                      if (p.isRent && p.deposit != null)
                        Text(
                          'Deposit ${formatRp(p.deposit!)}',
                          style: mt(
                            size: 13,
                            weight: FontWeight.w500,
                            color: MC.slate,
                          ),
                        ),
                      if (p.negotiable && !isMine)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            'Harga bisa nego',
                            style: mt(
                              size: 13,
                              weight: FontWeight.w500,
                              color: AppColors.success,
                            ),
                          ),
                        ),
                      if (isMine)
                        ..._ownerSection(p)
                      else ...[
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: _InfoBox(
                              icon: FeatureIcons.circleCheck,
                              label: 'Kondisi',
                              value: p.isUsed ? 'Second' : 'Baru',
                              onTap: () => _searchWith(
                                MarketFilter(condition: p.condition),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _InfoBox(
                              icon: _categoryIcon(p.categoryLabel),
                              label: 'Kategori',
                              value: p.categoryLabel,
                              onTap: () => _searchWith(
                                MarketFilter(category: p.categoryLabel),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _InfoBox(
                              icon: FeatureIcons.pin,
                              label: 'Serah terima',
                              value: p.meetingPoint == 'Luar Kampus'
                                  ? 'Barang besar'
                                  : 'COD kampus',
                              onTap: () => _searchWith(
                                MarketFilter(meetingPoint: p.meetingPoint),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Titik COD: ${p.meetingPoint}',
                        style: mt(
                          size: 12.5,
                          weight: FontWeight.w500,
                          color: MC.slate,
                        ),
                      ),
                      const SizedBox(height: 14),
                      const _SectionTitle('Deskripsi'),
                      Text(
                        p.description,
                        maxLines: _descExpanded ? null : 4,
                        overflow: _descExpanded
                            ? TextOverflow.visible
                            : TextOverflow.ellipsis,
                        style: const TextStyle(height: 1.45),
                      ),
                      if (p.description.length > 140)
                        GestureDetector(
                          onTap: () =>
                              setState(() => _descExpanded = !_descExpanded),
                          child: Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              _descExpanded ? 'Lebih sedikit' : 'Selengkapnya',
                              style: mt(
                                size: 14,
                                weight: FontWeight.w600,
                                color: MC.blue,
                              ),
                            ),
                          ),
                        ),
                      if (p.isUsed && p.defectNote != null) ...[
                        const SizedBox(height: 16),
                        const _SectionTitle('Kekurangan produk'),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.warning.withValues(alpha: .1),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(p.defectNote!),
                        ),
                      ],
                      const SizedBox(height: 16),
                      const _SectionTitle('Penjual'),
                      _SellerCard(seller: seller, isMine: isMine),
                      const SizedBox(height: 16),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        _bottomBar(p, isMine),
      ],
    );
  }

  List<MarketChat> _buyerChats(Product p) {
    final me = ref.read(currentUserProvider).id;
    final all = ref.watch(marketChatsProvider).value ?? const <MarketChat>[];
    return all
        .where(
          (c) =>
              c.productId == p.id &&
              c.sellerId == me &&
              c.status != MarketChatStatus.cancelled &&
              c.status != MarketChatStatus.closed,
        )
        .toList();
  }

  Future<void> _setStatusTab(Product p, int i) async {
    if (_busy || i == p.status.index) return;
    if (i == 1) {
      showSnack(
        context,
        'Dipesan berubah otomatis saat kesepakatan 2/2 di chat.',
      );
      return;
    }
    if (i == 2) {
      await _markSold(p);
      return;
    }
    await guarded(
      context,
      () => ref
          .read(marketRepositoryProvider)
          .setStatus(p.id, ProductStatus.available),
    );
  }

  /// Tampilan pemilik barang (desain "Edit Produk"): statistik, status,
  /// masa tayang, ubah/hapus, dan pratinjau deskripsi.
  List<Widget> _ownerSection(Product p) {
    final chats = _buyerChats(p);
    final offers = chats
        .where((c) => c.offers.any((o) => o.status == OfferStatus.pending))
        .length;
    final me = ref.watch(currentUserProvider);
    final saved = ref.watch(
      savedProductIdsProvider.select((s) => s.contains(p.id)),
    );
    var likes = 0;
    kDummyFavorites.forEach((user, ids) {
      if (user != me.username && ids.contains(p.id)) likes++;
    });
    if (saved) likes++;
    final daysLeft = p.expiresAt.difference(DateTime.now()).inDays.clamp(0, 999);
    final left = 3 - p.extensionCount;
    final sellLabel = p.isRent ? 'Disewakan' : (p.isFree ? 'Gratis' : 'Dijual');
    final tab = p.status == ProductStatus.sold
        ? 2
        : (p.status == ProductStatus.booked ? 1 : 0);
    Widget meta(WtsIcon icon, String t) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIcon(icon, size: 16, color: MC.slate),
        const SizedBox(width: 5),
        Text(t, style: mt(size: 12.5, weight: FontWeight.w500, color: MC.slate)),
      ],
    );
    return [
      const SizedBox(height: 10),
      Wrap(
        spacing: 14,
        runSpacing: 6,
        children: [
          meta(
            FeatureIcons.circleCheck,
            p.isUsed ? 'Second' : 'Baru',
          ),
          meta(_categoryIcon(p.categoryLabel), p.categoryLabel),
          meta(
            FeatureIcons.pin,
            p.meetingPoint == 'Luar Kampus' ? 'Barang besar' : 'COD kampus',
          ),
        ],
      ),
      const SizedBox(height: 16),
      Row(
        children: [
          Expanded(child: _StatBox(label: 'Suka', value: '$likes', icon: FeatureIcons.heart)),
          const SizedBox(width: 10),
          Expanded(child: _StatBox(label: 'Chat aktif', value: '${chats.length}', icon: FeatureIcons.chat)),
          const SizedBox(width: 10),
          Expanded(child: _StatBox(label: 'Tawaran', value: '$offers', icon: FeatureIcons.tag)),
        ],
      ),
      const SizedBox(height: 20),
      const _SectionTitle('Status produk'),
      PillSegmented(
        labels: [sellLabel, 'Dipesan', p.isRent ? 'Disewa' : 'Terjual'],
        index: tab,
        height: 44,
        onChanged: (i) => _setStatusTab(p, i),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Text(
          'Dipesan berubah otomatis saat kesepakatan 2/2. Kamu hanya bisa '
          'menandai Terjual lewat chat setelah serah terima.',
          style: mt(size: 12.5, weight: FontWeight.w500, color: MC.slate),
        ),
      ),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: MC.line),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tayang $daysLeft hari lagi',
                    style: mt(size: 15, weight: FontWeight.w800, color: MC.ink),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Perbarui agar tayang 30 hari lagi. Sisa ${left < 0 ? 0 : left} kali.',
                    style: mt(size: 12.5, weight: FontWeight.w500, color: MC.slate),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 104,
              child: OutlineBlueButton(
                label: 'Perbarui',
                onTap: _busy || p.isSold || left <= 0 ? null : () => _extend(p),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      Row(
        children: [
          Expanded(
            child: OutlineBlueButton(
              label: 'Edit detail produk',
              onTap: _busy ? null : () => context.push('/market/edit/${p.id}'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              onTap: _busy ? null : () => _delete(p),
              child: Container(
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: MC.red.withValues(alpha: .35)),
                ),
                child: Text(
                  'Hapus produk',
                  style: mt(size: 14, weight: FontWeight.w700, color: MC.red),
                ),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 22),
      const _SectionTitle('Preview detail produk'),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: MC.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Deskripsi',
              style: mt(size: 15, weight: FontWeight.w800, color: MC.ink),
            ),
            const SizedBox(height: 8),
            Text(
              p.description,
              maxLines: _descExpanded ? null : 4,
              overflow:
                  _descExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
              style: const TextStyle(height: 1.45),
            ),
            if (p.description.length > 140)
              GestureDetector(
                onTap: () => setState(() => _descExpanded = !_descExpanded),
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    _descExpanded ? 'Lebih sedikit' : 'Baca selengkapnya',
                    style: mt(size: 14, weight: FontWeight.w600, color: MC.blue),
                  ),
                ),
              ),
            if (p.isUsed && p.defectNote != null) ...[
              const SizedBox(height: 12),
              Text(
                'Minus: ${p.defectNote}',
                style: mt(size: 13, weight: FontWeight.w500, color: MC.slate),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 16),
    ];
  }

  Widget _bottomBar(Product p, bool isMine) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    Widget actions;
    if (isMine) {
      final n = _buyerChats(p).length;
      actions = GradientButton(
        label: n == 0 ? 'Belum ada chat pembeli' : 'Lihat $n chat pembeli',
        glow: true,
        onTap: n == 0
            ? null
            : () => context.push('/market/product/${p.id}/chats'),
      );
    } else if (p.isSold) {
      actions = SizedBox(
        height: 52,
        child: Center(
          child: Text(
            'Barang ini sudah ${p.isRent ? 'disewa' : 'terjual'}.',
            style: mt(size: 15, weight: FontWeight.w700, color: MC.slate),
          ),
        ),
      );
    } else {
      actions = Row(
        children: [
          if (p.negotiable) ...[
            Expanded(
              flex: 2,
              child: OutlineBlueButton(
                label: 'Tawar',
                onTap: _busy ? null : () => _chatSeller(p, withOffer: true),
              ),
            ),
            const SizedBox(width: 16),
          ],
          Expanded(
            flex: 3,
            child: GradientButton(
              label: 'Chat Penjual',
              glow: true,
              onTap: _busy ? null : () => _chatSeller(p),
            ),
          ),
        ],
      );
    }
    return Container(
      color: Colors.white,
      padding: EdgeInsets.fromLTRB(22, 14, 22, 16 + bottom),
      child: actions,
    );
  }
}

class _MoreMenu extends StatelessWidget {
  const _MoreMenu({
    required this.isMine,
    required this.onCopy,
    required this.onReport,
    required this.onDelete,
    this.onModerate,
  });

  final bool isMine;
  final VoidCallback onCopy;
  final VoidCallback onReport;
  final VoidCallback onDelete;

  /// Hanya untuk moderator/admin (barang orang lain).
  final VoidCallback? onModerate;

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (btnContext) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () async {
          final v = await showWtsMenu<String>(
            btnContext,
            items: [
              const WtsMenuItem(
                value: 'copy',
                icon: Icons.link_rounded,
                label: 'Salin tautan',
              ),
              if (!isMine)
                const WtsMenuItem(
                  value: 'report',
                  icon: Icons.flag_outlined,
                  label: 'Laporkan',
                  tone: WtsMenuTone.danger,
                ),
              if (onModerate != null)
                const WtsMenuItem(
                  value: 'moderate',
                  icon: Icons.shield_outlined,
                  label: 'Moderasi barang',
                  tone: WtsMenuTone.danger,
                ),
              if (isMine)
                const WtsMenuItem(
                  value: 'delete',
                  icon: Icons.delete_outline_rounded,
                  label: 'Hapus barang',
                  tone: WtsMenuTone.danger,
                ),
            ],
          );
          switch (v) {
            case 'copy':
              onCopy();
            case 'report':
              onReport();
            case 'delete':
              onDelete();
            case 'moderate':
              onModerate?.call();
          }
        },
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .92),
            shape: BoxShape.circle,
            boxShadow: softShadow(.10, 14),
          ),
          child: const AppIcon(FeatureIcons.moreVert, size: 22, color: MC.ink),
        ),
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  const _InfoBox({
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
  });

  final WtsIcon icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: _box(),
    );
  }

  Widget _box() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF9FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFF0F2F7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIcon(icon, size: 22, color: MC.orangeIcon),
          const SizedBox(height: 10),
          Text(
            label,
            style: mt(size: 11, weight: FontWeight.w500, color: MC.slate),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: mt(size: 12.5, weight: FontWeight.w700, color: AppColors.ink),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: mt(size: 15, weight: FontWeight.w800, color: AppColors.ink),
      ),
    );
  }
}

class _SellerCard extends StatelessWidget {
  const _SellerCard({required this.seller, required this.isMine});

  final AppUser seller;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    // Ketuk kartu penjual = buka profilnya (layar Profil yang sama dengan Home).
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => openAuthorProfile(context, seller.username),
      child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5E9F0)),
      ),
      child: Row(
        children: [
          AppUserAvatar(user: seller, size: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        isMine ? '${seller.name} (kamu)' : seller.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: mt(
                          size: 14.5,
                          weight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Icon(
                      Icons.verified_rounded,
                      size: 17,
                      color: MC.blue,
                    ),
                  ],
                ),
                Text(
                  '${seller.major ?? 'Mahasiswa'} · Mahasiswa terverifikasi',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: mt(size: 12, weight: FontWeight.w500, color: MC.slate),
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

/// Tombol simpan (hati) + jumlah penyuka di baris atas detail.
class _SaveChip extends ConsumerWidget {
  const _SaveChip({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(
      savedProductIdsProvider.select((s) => s.contains(product.id)),
    );
    final me = ref.watch(currentUserProvider);
    var count = 0;
    kDummyFavorites.forEach((user, ids) {
      if (user != me.username && ids.contains(product.id)) count++;
    });
    if (saved) count++;
    return GestureDetector(
      onTap: () =>
          ref.read(savedProductIdsProvider.notifier).toggle(product.id),
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: const Color(0xFFE5E9F0)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(
              saved ? FeatureIcons.heartFilled : FeatureIcons.heart,
              size: 18,
              color: saved ? AppColors.danger : AppColors.ink,
            ),
            const SizedBox(width: 6),
            Text(
              '$count',
              style: mt(size: 13, weight: FontWeight.w700, color: MC.ink),
            ),
          ],
        ),
      ),
    );
  }
}


class _StatBox extends StatelessWidget {
  const _StatBox({required this.label, required this.value, required this.icon});

  final String label;
  final String value;
  final WtsIcon icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MC.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: mt(size: 12.5, weight: FontWeight.w500, color: MC.slate)),
          const SizedBox(height: 6),
          Row(
            children: [
              AppIcon(icon, size: 18, color: MC.ink),
              const SizedBox(width: 6),
              Text(value, style: mt(size: 20, weight: FontWeight.w800, color: MC.ink)),
            ],
          ),
        ],
      ),
    );
  }
}
