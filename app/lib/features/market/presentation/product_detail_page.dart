import 'package:flutter/material.dart';
import 'package:wts/shared/widgets/app_icons.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wts/core/session/session.dart';
import 'package:wts/core/utils/format.dart';
import 'package:wts/core/utils/guard.dart';
import 'package:wts/features/chat/presentation/chat_ui.dart';
import 'package:wts/features/chat/presentation/market_chat_providers.dart';
import 'package:wts/features/chat/presentation/market_chat_sheets.dart';
import 'package:wts/features/market/domain/product.dart';
import 'package:wts/core/theme/app_colors.dart';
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

/// Tinggi galeri foto = 46% tinggi layar (hampir setengah layar).
const double _kHeroFraction = .46;

/// Ikon kategori (nama kategori = daftar asli [kProductCategories]).
WtsIcon _categoryIcon(String category) {
  switch (category) {
    case 'IoT':
      return FeatureIcons.memory;
    case 'Buku/Modul':
      return FeatureIcons.fileText;
    case 'Alat Praktikum':
      return FeatureIcons.science;
    case 'Pakaian/Almamater':
      return FeatureIcons.clothes;
    case 'Laptop & Aksesoris':
      return FeatureIcons.laptop;
    case 'Elektronik':
      return FeatureIcons.plug;
    case 'ATK':
      return FeatureIcons.draw;
    case 'Perlengkapan Kos':
      return FeatureIcons.chair;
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
    OfferDraft? draft;
    if (withOffer) {
      // Sheet kesepakatan yang sama dengan di ruang chat: harga + waktu + tempat.
      final seller = userById(p.sellerId);
      final name = firstName(seller);
      final n = DateTime.now();
      draft = await showEditOfferSheet(
        context,
        title: 'Ajukan kesepakatan',
        subtitle: '$name harus menyetujui harga, waktu, dan tempat sekaligus.',
        baseLabel: 'Harga produk ${chatRp(p.price)}',
        basePrice: p.price,
        step: -5000,
        initialMeetAt: DateTime(n.year, n.month, n.day + 1, 10),
        initialPlace: p.meetingPoint,
        warning:
            'Kesepakatan resmi setelah $name menyetujui harga, waktu, dan tempat.',
      );
      if (draft == null || !mounted) return;
    }
    await _run(() async {
      final repo = ref.read(marketChatRepositoryProvider);
      final chatId = await guarded(context, () async {
        final id = await repo.openChat(p.id);
        if (draft != null) {
          await repo.sendOffer(
            id,
            draft.price,
            meetAt: draft.meetAt,
            place: draft.place,
          );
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
          .markSold(p.id),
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
                  const Expanded(
                    child: EmptyState(
                      icon: FeatureIcons.package,
                      title: 'Barang tidak ditemukan',
                      message: 'Barang sudah dihapus atau kedaluwarsa.',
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
    // Berlangganan supaya halaman ikut diperbarui saat status simpan berubah.
    ref.watch(savedProductIdsProvider.select((s) => s.contains(p.id)));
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
                          RoundIconButton(
                            icon: FeatureIcons.chevronLeft,
                            iconSize: 20,
                            size: 46,
                            background: Colors.white.withValues(alpha: .92),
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
                      Row(
                        children: [
                          ToneStatusPill(
                            label: p.statusLabel,
                            color: productStatusColor(p.status),
                          ),
                          const SizedBox(width: 8),
                          ToneStatusPill(
                            label: p.isRent ? 'Sewa' : 'Jual',
                            color: AppColors.primary,
                          ),
                          const Spacer(),
                          Text(
                            'Tayang ${timeAgo(p.createdAt)}',
                            style: mt(
                              size: 12,
                              weight: FontWeight.w500,
                              color: MC.slate,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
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
                      if (p.negotiable)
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
                              icon: _categoryIcon(p.category),
                              label: 'Kategori',
                              value: p.category,
                              onTap: () => _searchWith(
                                MarketFilter(category: p.category),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _InfoBox(
                              icon: FeatureIcons.pin,
                              label: 'Titik COD',
                              value: p.meetingPoint,
                              onTap: () => _searchWith(
                                MarketFilter(meetingPoint: p.meetingPoint),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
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
                      if (p.usageNote != null && p.usageNote!.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        const _SectionTitle('Catatan pemakaian'),
                        Text(p.usageNote!),
                      ],
                      const SizedBox(height: 16),
                      const _SectionTitle('Penjual'),
                      _SellerCard(seller: seller, isMine: isMine),
                      if (isMine) ...[
                        const SizedBox(height: 16),
                        Text(
                          'Kedaluwarsa dalam ${remaining(p.expiresAt)} '
                          '(diperpanjang ${p.extensionCount}/3 kali)',
                          style: mt(
                            size: 12,
                            weight: FontWeight.w500,
                            color: MC.slate,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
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

  Widget _bottomBar(Product p, bool isMine) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    Widget actions;
    if (isMine) {
      actions = Row(
        children: [
          RoundIconButton(
            icon: FeatureIcons.trash,
            color: MC.red,
            size: 52,
            shadow: false,
            background: Colors.white,
            onTap: _busy ? null : () => _delete(p),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: OutlineBlueButton(
              label: 'Perpanjang',
              onTap: _busy || p.isSold ? null : () => _extend(p),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GradientButton(
              label: p.isRent ? 'Tandai disewa' : 'Tandai terjual',
              onTap: _busy || p.isSold ? null : () => _markSold(p),
            ),
          ),
        ],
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
          Expanded(
            flex: 2,
            child: OutlineBlueButton(
              label: 'Tawar',
              onTap: _busy ? null : () => _chatSeller(p, withOffer: true),
            ),
          ),
          const SizedBox(width: 16),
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
                Text(
                  isMine ? '${seller.name} (kamu)' : seller.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: mt(
                    size: 14,
                    weight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  seller.major ?? '',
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