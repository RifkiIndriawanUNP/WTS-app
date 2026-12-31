import 'dart:math' as math;

import 'package:wts/core/theme/dark_palette.dart';
import 'package:wts/shared/widgets/motion.dart';
import 'package:wts/shared/widgets/skeletons.dart';
import 'package:wts/shared/widgets/wts_back_button.dart';
import 'package:wts/shared/widgets/liquid_glass.dart';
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
import 'package:wts/features/chat/presentation/chat_ui.dart';
import 'package:wts/features/chat/presentation/market_chat_sheets.dart';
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
const double _kHeroFraction = .45;

/// Warna ikon kategori agar tiap kategori mudah dibedakan.
Color _categoryColor(String category) {
  switch (category) {
    case 'IoT':
      return const Color(0xFF4F46E5);
    case 'Buku':
    case 'Buku/Modul':
      return const Color(0xFFB45309);
    case 'Alat Praktikum':
    case 'Jasa':
      return const Color(0xFF0F766E);
    case 'Jas Lab':
    case 'Pakaian/Almamater':
      return const Color(0xFFDB2777);
    case 'Laptop & Aksesoris':
    case 'Elektronik':
      return const Color(0xFF2563EB);
    case 'Alat Tulis/Gambar':
      return const Color(0xFF7C3AED);
    case 'Perlengkapan Kos':
    case 'Perabot':
    case 'Kos':
      return const Color(0xFF0891B2);
    default:
      return const Color(0xFF64748B);
  }
}

/// Warna ikon kondisi produk (Baru vs Second).
Color _conditionColor(ItemCondition condition) =>
    condition == ItemCondition.used
    ? const Color(0xFFD97706)
    : const Color(0xFF059669);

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
  final PageController _pageController = PageController();
  int _imageIndex = 0;
  bool _busy = false;
  bool _descExpanded = false;
  bool _defectExpanded = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _selectImage(int index) {
    if (index == _imageIndex) return;
    setState(() => _imageIndex = index);
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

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
    OfferDraft? draft;
    if (withOffer) {
      // Hanya harga; tempat & waktu dijadwalkan lewat tombol + di chat.
      final seller = userById(p.sellerId);
      final name = firstName(seller);
      final n = DateTime.now();
      draft = await showEditOfferSheet(
        context,
        title: 'Tawar harga',
        subtitle: '$name harus menyetujui harga ini.',
        withMeetup: false,
        ctaLabel: 'Kirim tawaran',
        baseLabel: 'Harga produk ${chatRp(p.price)}',
        basePrice: p.price,
        step: -5000,
        initialMeetAt: DateTime(n.year, n.month, n.day + 1, 10),
        initialPlace: p.meetingPoint,
        warning: 'Kesepakatan resmi setelah $name menyetujui harga.',
      );
      if (draft == null || !mounted) return;
    }
    await _run(() async {
      final repo = ref.read(marketChatRepositoryProvider);
      final chatId = await guarded(context, () async {
        final id = await repo.openChat(p.id);
        if (draft != null) {
          await repo.sendOffer(id, draft.price);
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
      () => ref.read(marketRepositoryProvider).markSold(p.id),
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
      backgroundColor: Colors.white.surfaceTone,
      body: async.when(
        loading: () => const ProductDetailSkeleton(),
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
    final size = MediaQuery.sizeOf(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    final heroHeight = math.min(
      size.height * _kHeroFraction,
      (size.width - 32) * 1.02,
    );
    final total = p.photoBytesList.isNotEmpty
        ? p.photoBytesList.length
        : (p.imageUrls.isNotEmpty ? p.imageUrls.length : p.imageCount);
    final safeIndex = _imageIndex.clamp(0, math.max(0, total - 1));

    return Stack(
      children: [
        Positioned.fill(
          child: Column(
            children: [
              // Top bar: tombol kembali, judul Produk di tengah, menu titik tiga.
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                  child: Row(
                    children: [
                      WtsBackButton(onTap: () => context.pop()),
                      Expanded(
                        child: Text(
                          'Produk',
                          textAlign: TextAlign.center,
                          style: mt(
                            size: 16,
                            weight: FontWeight.w700,
                            color: AppColors.ink.textTone,
                          ),
                        ),
                      ),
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
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.only(bottom: 108 + bottom),
                  children: [
                    // Kartu foto membulat + thumbnail melayang di bawah.
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: SizedBox(
                        height: heroHeight,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              PageView.builder(
                                controller: _pageController,
                                itemCount: total,
                                onPageChanged: (i) =>
                                    setState(() => _imageIndex = i),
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
                              if (total > 1) ...[
                                // Scrim bawah tipis agar thumbnail tetap kontras.
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  bottom: 0,
                                  height: 118,
                                  child: IgnorePointer(
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topCenter,
                                          end: Alignment.bottomCenter,
                                          colors: [
                                            const Color(0x00000000),
                                            Colors.black.withValues(alpha: .42),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  bottom: 14,
                                  child: _ThumbnailStrip(
                                    product: p,
                                    total: total,
                                    currentIndex: safeIndex.toInt(),
                                    onSelect: _selectImage,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (!isMine)
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFD9480F),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    p.kindLabel.toUpperCase(),
                                    style: mt(
                                      size: 10.5,
                                      weight: FontWeight.w600,
                                      color: Colors.white,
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
                                    color: MC.slate.textTone,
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
                              size: 17,
                              weight: FontWeight.w800,
                              color: AppColors.ink.textTone,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            p.priceLabel,
                            style: mt(
                              size: 19,
                              weight: FontWeight.w800,
                              color: MC.orangeDeep.textTone,
                            ),
                          ),
                          if (p.isRent && p.deposit != null)
                            Text(
                              'Deposit ${formatRp(p.deposit!)}',
                              style: mt(
                                size: 13,
                                weight: FontWeight.w500,
                                color: MC.slate.textTone,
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
                                  color: AppColors.success.textTone,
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
                                    iconColor: _conditionColor(p.condition),
                                    label: 'Kondisi',
                                    value: p.isUsed ? 'Second' : 'Baru',
                                    onTap: () => _searchWith(
                                      MarketFilter(condition: p.condition),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: _InfoBox(
                                    icon: _categoryIcon(p.categoryLabel),
                                    iconColor: _categoryColor(p.categoryLabel),
                                    label: 'Kategori',
                                    value: p.categoryLabel,
                                    onTap: () => _searchWith(
                                      MarketFilter(category: p.categoryLabel),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: _InfoBox(
                                    icon: FeatureIcons.pin,
                                    iconColor: const Color(0xFFDC2626),
                                    label: 'Serah terima',
                                    value: p.meetingPoint == 'Luar Kampus'
                                        ? 'Barang besar'
                                        : 'COD kampus',
                                    onTap: () => _searchWith(
                                      MarketFilter(
                                        meetingPoint: p.meetingPoint,
                                      ),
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
                                color: MC.slate.textTone,
                              ),
                            ),
                            const SizedBox(height: 14),
                            const _SectionTitle('Deskripsi'),
                            _ExpandableText(
                              text: p.description,
                              expanded: _descExpanded,
                              onToggle: () => setState(
                                () => _descExpanded = !_descExpanded,
                              ),
                            ),
                            if (p.isUsed && p.defectNote == null) ...[
                              const SizedBox(height: 12),
                              Text(
                                '✓ Gak ada minus',
                                style: mt(
                                  size: 13,
                                  weight: FontWeight.w700,
                                  color: AppColors.success.textTone,
                                ),
                              ),
                            ],
                            if (p.isUsed && p.defectNote != null) ...[
                              const SizedBox(height: 16),
                              const _SectionTitle('Kekurangan produk'),
                              _ExpandableText(
                                text: p.defectNote!,
                                expanded: _defectExpanded,
                                onToggle: () => setState(
                                  () => _defectExpanded = !_defectExpanded,
                                ),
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
                  ],
                ),
              ),
            ],
          ),
        ),
        Positioned(left: 0, right: 0, bottom: 0, child: _bottomBar(p, isMine)),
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

  /// Tampilan pemilik barang (desain "Edit Produk"): statistik, status,
  /// masa tayang, ubah/hapus, dan pratinjau deskripsi.
  List<Widget> _ownerSection(Product p) {
    final chats = _buyerChats(p);
    final offers = chats
        .where((c) => c.offers.any((o) => o.status == OfferStatus.pending))
        .length;
    final daysLeft = p.expiresAt
        .difference(DateTime.now())
        .inDays
        .clamp(0, 999);
    final left = 3 - p.extensionCount;
    final sellLabel = p.isRent ? 'Disewakan' : (p.isFree ? 'Gratis' : 'Dijual');
    final tab = p.status == ProductStatus.sold
        ? 2
        : (p.status == ProductStatus.booked ? 1 : 0);
    Widget meta(WtsIcon icon, String t) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIcon(icon, size: 16, color: MC.slate.textTone),
        const SizedBox(width: 5),
        Text(
          t,
          style: mt(
            size: 12.5,
            weight: FontWeight.w500,
            color: MC.slate.textTone,
          ),
        ),
      ],
    );
    return [
      const SizedBox(height: 10),
      Wrap(
        spacing: 14,
        runSpacing: 6,
        children: [
          meta(FeatureIcons.circleCheck, p.isUsed ? 'Second' : 'Baru'),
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
          Expanded(
            child: _StatBox(
              label: 'Hari tayang',
              value: '$daysLeft',
              icon: FeatureIcons.clock,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _StatBox(
              label: 'Chat aktif',
              value: '${chats.length}',
              icon: FeatureIcons.chat,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _StatBox(
              label: 'Tawaran',
              value: '$offers',
              icon: FeatureIcons.tag,
            ),
          ),
        ],
      ),
      const SizedBox(height: 20),
      const _SectionTitle('Status produk'),
      PillSegmented(
        labels: [sellLabel, 'Dipesan', p.isRent ? 'Disewa' : 'Terjual'],
        index: tab,
        height: 44,
        onChanged: (_) {},
      ),
      Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Text(
          'Dipesan berubah otomatis saat kesepakatan 2/2 di chat. Tandai '
          '${p.isRent ? 'disewa' : 'terjual'} lewat tombol di bawah atau di chat.',
          style: mt(
            size: 12.5,
            weight: FontWeight.w500,
            color: MC.slate.textTone,
          ),
        ),
      ),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: MC.line.lineTone),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tayang $daysLeft hari lagi',
                    style: mt(
                      size: 15,
                      weight: FontWeight.w800,
                      color: MC.ink.textTone,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Perbarui agar tayang 30 hari lagi. Sisa ${left < 0 ? 0 : left} kali.',
                    style: mt(
                      size: 12.5,
                      weight: FontWeight.w500,
                      color: MC.slate.textTone,
                    ),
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
              label: p.isRent ? 'Tandai disewa' : 'Tandai terjual',
              onTap: _busy || p.isSold ? null : () => _markSold(p),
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
                  style: mt(
                    size: 14,
                    weight: FontWeight.w700,
                    color: MC.red.textTone,
                  ),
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
          border: Border.all(color: MC.line.lineTone),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Deskripsi',
              style: mt(
                size: 15,
                weight: FontWeight.w800,
                color: MC.ink.textTone,
              ),
            ),
            const SizedBox(height: 8),
            _ExpandableText(
              text: p.description,
              expanded: _descExpanded,
              onToggle: () => setState(() => _descExpanded = !_descExpanded),
            ),
            if (p.isUsed && p.defectNote == null) ...[
              const SizedBox(height: 12),
              Text(
                '✓ Gak ada minus',
                style: mt(
                  size: 13,
                  weight: FontWeight.w700,
                  color: AppColors.success.textTone,
                ),
              ),
            ],
            if (p.isUsed && p.defectNote != null) ...[
              const SizedBox(height: 12),
              Text(
                'Kekurangan produk',
                style: mt(
                  size: 15,
                  weight: FontWeight.w800,
                  color: MC.ink.textTone,
                ),
              ),
              const SizedBox(height: 6),
              _ExpandableText(
                text: p.defectNote!,
                expanded: _defectExpanded,
                onToggle: () =>
                    setState(() => _defectExpanded = !_defectExpanded),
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
      actions = GradientButton(
        label: p.isSold
            ? 'Barang ini sudah ${p.isRent ? 'disewa' : 'terjual'}'
            : (p.isRent ? 'Tandai disewa' : 'Tandai terjual'),
        glow: true,
        onTap: _busy || p.isSold ? null : () => _markSold(p),
      );
    } else if (p.isSold) {
      actions = SizedBox(
        height: 52,
        child: Center(
          child: Text(
            'Barang ini sudah ${p.isRent ? 'disewa' : 'terjual'}.',
            style: mt(
              size: 15,
              weight: FontWeight.w700,
              color: MC.slate.textTone,
            ),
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
    final bg = Colors.white.surfaceTone;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [bg.withValues(alpha: 0), bg.withValues(alpha: 0.82), bg],
          stops: const [0.0, 0.45, 1.0],
        ),
      ),
      padding: EdgeInsets.fromLTRB(22, 34, 22, 16 + bottom),
      child: actions,
    );
  }
}

/// Deretan thumbnail melayang di bagian bawah kartu foto produk.
/// Foto aktif tampil lebih tinggi berbentuk kapsul berbingkai putih.
class _ThumbnailStrip extends StatelessWidget {
  const _ThumbnailStrip({
    required this.product,
    required this.total,
    required this.currentIndex,
    required this.onSelect,
  });

  final Product product;
  final int total;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            for (var i = 0; i < total; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              _ThumbItem(
                product: product,
                index: i,
                active: i == currentIndex,
                onTap: () => onSelect(i),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ThumbItem extends StatelessWidget {
  const _ThumbItem({
    required this.product,
    required this.index,
    required this.active,
    required this.onTap,
  });

  final Product product;
  final int index;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(active ? 22 : 18);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        width: active ? 58 : 52,
        height: active ? 80 : 52,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(
            color: active ? Colors.white : Colors.white.withValues(alpha: 0.72),
            width: active ? 2 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: active ? 0.28 : 0.16),
              blurRadius: active ? 10 : 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(active ? 20 : 16.8),
          child: Opacity(
            opacity: active ? 1.0 : 0.88,
            child: ProductMedia(
              product: product,
              index: index,
              circle: 26,
              iconSize: 16,
            ),
          ),
        ),
      ),
    );
  }
}

/// Memotong teks dengan aman agar tidak membelah pasangan surrogate UTF-16.
String _safeCut(String text, int offset) {
  final end = offset.clamp(0, text.length);
  if (end > 0 && end < text.length) {
    final unit = text.codeUnitAt(end - 1);
    if (unit >= 0xD800 && unit <= 0xDBFF) {
      return text.substring(0, end - 1).trimRight();
    }
  }
  return text.substring(0, end).trimRight();
}

/// Teks ringkas 2 baris dengan "...selengkapnya" inline; diketuk membuka teks
/// penuh dengan "...lebih sedikit" untuk meringkas kembali.
class _ExpandableText extends StatelessWidget {
  const _ExpandableText({
    required this.text,
    required this.expanded,
    required this.onToggle,
  });

  final String text;
  final bool expanded;
  final VoidCallback onToggle;

  static const String _moreToken = '...selengkapnya';
  static const String _lessToken = ' ...lebih sedikit';
  static const int _maxLines = 2;

  @override
  Widget build(BuildContext context) {
    final bodyStyle = mt(
      size: 13.5,
      weight: FontWeight.w400,
      color: AppColors.ink.textTone,
    ).copyWith(height: 1.45);
    final toggleStyle = mt(
      size: 13,
      weight: FontWeight.w600,
      color: MC.blue.textTone,
    ).copyWith(height: 1.45);

    if (expanded) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onToggle,
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(text: text, style: bodyStyle),
              TextSpan(text: _lessToken, style: toggleStyle),
            ],
          ),
        ),
      );
    }

    final textScaler = MediaQuery.textScalerOf(context);
    final textDirection = Directionality.of(context);
    return LayoutBuilder(
      builder: (context, c) {
        if (!c.maxWidth.isFinite || c.maxWidth <= 0) {
          return Text(text, style: bodyStyle, maxLines: _maxLines);
        }

        bool exceeds(InlineSpan span) {
          final tp = TextPainter(
            text: span,
            maxLines: _maxLines,
            textDirection: textDirection,
            textScaler: textScaler,
          )..layout(maxWidth: c.maxWidth);
          return tp.didExceedMaxLines;
        }

        final baseSpan = TextSpan(text: text, style: bodyStyle);
        if (!exceeds(baseSpan)) {
          return Text(text, style: bodyStyle);
        }

        final moreTp = TextPainter(
          text: TextSpan(text: ' $_moreToken', style: toggleStyle),
          textDirection: textDirection,
          textScaler: textScaler,
        )..layout();
        final textTp = TextPainter(
          text: baseSpan,
          maxLines: _maxLines,
          textDirection: textDirection,
          textScaler: textScaler,
        )..layout(maxWidth: c.maxWidth);

        final pos = textTp.getPositionForOffset(
          Offset(
            math.max(0, c.maxWidth - moreTp.width - 4),
            math.max(0, textTp.height - 2),
          ),
        );
        var cut = _safeCut(text, pos.offset);

        var attempts = 0;
        while (cut.isNotEmpty && attempts < 60) {
          final candidate = TextSpan(
            children: [
              TextSpan(text: cut, style: bodyStyle),
              TextSpan(text: ' $_moreToken', style: toggleStyle),
            ],
          );
          if (!exceeds(candidate)) break;
          final lastSpace = cut.lastIndexOf(RegExp(r'\s+'));
          if (lastSpace > 0 && attempts < 15) {
            cut = cut.substring(0, lastSpace).trimRight();
          } else {
            cut = _safeCut(cut, cut.length - 2);
          }
          attempts++;
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onToggle,
          child: SizedBox(
            width: c.maxWidth,
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: cut, style: bodyStyle),
                  TextSpan(text: ' $_moreToken', style: toggleStyle),
                ],
              ),
              maxLines: _maxLines,
              overflow: TextOverflow.clip,
            ),
          ),
        );
      },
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
        child: LiquidGlass(
          child: SizedBox(
            width: 46,
            height: 46,
            child: Center(
              child: AppIcon(
                FeatureIcons.moreVert,
                size: 22,
                color: MC.ink.textTone,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  const _InfoBox({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.onTap,
  });

  final WtsIcon icon;
  final Color iconColor;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: '$label: $value',
      child: Material(
        color: const Color(0xFFF9FAFC).surfaceTone,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: const Color(0xFFF0F2F7).lineTone),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 10, 6, 9),
            child: Column(
              children: [
                AppIcon(icon, size: 20, color: iconColor.textTone),
                const SizedBox(height: 7),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: mt(
                    size: 12,
                    weight: FontWeight.w800,
                    color: AppColors.ink.textTone,
                  ).copyWith(height: 1.2),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: mt(
                    size: 10.5,
                    weight: FontWeight.w500,
                    color: MC.slate.textTone,
                  ),
                ),
              ],
            ),
          ),
        ),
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
        style: mt(
          size: 15,
          weight: FontWeight.w800,
          color: AppColors.ink.textTone,
        ),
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
          color: Colors.white.surfaceTone,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Color(0xFFE5E9F0).lineTone),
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
                            color: AppColors.ink.textTone,
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Icon(
                        Icons.verified_rounded,
                        size: 17,
                        color: MC.blue.textTone,
                      ),
                    ],
                  ),
                  Text(
                    '${seller.major ?? 'Mahasiswa'} · Mahasiswa terverifikasi',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: mt(
                      size: 12,
                      weight: FontWeight.w500,
                      color: MC.slate.textTone,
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

/// Tombol love di baris atas detail, dengan jumlah love.
class _SaveChip extends ConsumerWidget {
  const _SaveChip({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(
      savedProductIdsProvider.select((s) => s.contains(product.id)),
    );
    return GestureDetector(
      onTap: () =>
          ref.read(savedProductIdsProvider.notifier).toggle(product.id),
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: Colors.white.surfaceTone,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: Color(0xFFE5E9F0).lineTone),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Pop(
              value: saved,
              child: AppIcon(
                saved ? FeatureIcons.heartFilled : FeatureIcons.heart,
                size: 18,
                color: saved
                    ? AppColors.danger.textTone
                    : AppColors.ink.textTone,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              '${product.loveCount(saved)}',
              style: mt(
                size: 13,
                weight: FontWeight.w700,
                color: MC.ink.textTone,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final WtsIcon icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: MC.line.lineTone),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: mt(
              size: 12.5,
              weight: FontWeight.w500,
              color: MC.slate.textTone,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              AppIcon(icon, size: 18, color: MC.ink.textTone),
              const SizedBox(width: 6),
              Text(
                value,
                style: mt(
                  size: 20,
                  weight: FontWeight.w800,
                  color: MC.ink.textTone,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
