import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/home_ui.dart';
import '../../data/post_repository.dart';
import '../../domain/post.dart';
import '../providers/feed_providers.dart';
import '../providers/home_shortcut_providers.dart';
import '../widgets/feed_states.dart';
import '../widgets/image_viewer.dart';
import '../widgets/post_actions.dart';
import '../widgets/post_card.dart';
import '../widgets/post_card_skeleton.dart';
import '../widgets/post_comments_sheet.dart';
import '../widgets/post_filter_sheet.dart';
import '../widgets/post_navigation.dart';
import '../widgets/shortcut_editor_sheet.dart';
import 'post_detail_screen.dart';
import 'post_form_screen.dart';
import 'post_search_screen.dart';
import '../../../../shared/widgets/app_icons.dart';
import '../../../../core/router/nav_collapse.dart';
import '../../../../shared/widgets/soft_ui.dart';
import '../../../../shared/widgets/top_dock.dart';

/// Tab Home (WTS Share): linimasa komunitas. Dipasang A sebagai tab pertama.
class HomeTab extends ConsumerStatefulWidget {
  const HomeTab({
    super.key,
    this.onCompose,
    this.onOpenPost,
    this.onOpenProfile,
  });

  /// Tombol "+". Kosong = membuka PostFormScreen lewat Navigator; A dapat
  /// menggantinya dengan `context.push(TimelineRoutes.compose)`.
  final VoidCallback? onCompose;

  /// Buka detail postingan. Kosong = membuka PostDetailScreen lewat Navigator;
  /// A dapat menggantinya dengan `context.push(TimelineRoutes.detailPath(id))`.
  final ValueChanged<Post>? onOpenPost;

  /// Dipertahankan agar pemanggil lama tetap kompatibel. Desain Home baru
  /// tidak menampilkan avatar di header (profil ada di tab Profil).
  final VoidCallback? onOpenProfile;

  @override
  ConsumerState<HomeTab> createState() => _HomeTabState();
}

/// Ukuran tombol buat postingan.
const double _fabSize = 52;

/// Gulir (px) setelah itu header menghilang & tombol cari/filter menjadi
/// kapsul vertikal.
const double _collapseAt = 110;

class _HomeTabState extends ConsumerState<HomeTab> {
  final ScrollController _scroll = ScrollController();
  bool _collapsed = false;

  // Dock tombol top bar (gaya Market): Cari + Filter terbang ke tepi kanan
  // saat header tergulir keluar.
  final _dockAnchors = [DockAnchor(0), DockAnchor(1)];
  final GlobalKey _stackKey = GlobalKey();
  int _dockMask = 0;
  double _dockTrigger = double.infinity;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    for (final a in _dockAnchors) {
      a.active.dispose();
    }
    super.dispose();
  }

  /// Ukur tombol header relatif terhadap Stack layar (koordinat konten).
  void _measureDock() {
    if (!mounted) {
      return;
    }
    final stack = _stackKey.currentContext?.findRenderObject();
    if (stack is! RenderBox || !stack.attached) {
      return;
    }
    final off = _scroll.hasClients ? _scroll.offset : 0.0;
    for (final a in _dockAnchors) {
      final box = a.key.currentContext?.findRenderObject();
      if (box is RenderBox && box.attached && box.hasSize) {
        final g = box.localToGlobal(Offset.zero, ancestor: stack);
        a.rect = Rect.fromLTWH(g.dx, g.dy + off, box.size.width, box.size.height);
      }
    }
    final r = _dockAnchors.first.rect;
    if (r != null) {
      _dockTrigger = r.top;
    }
  }

  void _onScroll() {
    if (!_scroll.hasClients) {
      return;
    }
    final px = _scroll.position.pixels;
    final docked = px > _dockTrigger - (_dockMask != 0 ? 8 : 0);
    final mask = docked ? 3 : 0;
    if (mask != _dockMask) {
      setState(() => _dockMask = mask);
    }
    final collapsed = px > _collapseAt;
    if (collapsed != _collapsed) {
      setState(() => _collapsed = collapsed);
    }
    // Navbar bawah ikut menyusut/membesar (MainShell); tombol buat postingan
    // bergeser mengikutinya.
    applyNavScrollDirection(ref, _scroll.position.userScrollDirection);
    if (px > _scroll.position.maxScrollExtent - 600) {
      ref.read(feedControllerProvider.notifier).loadMore();
    }
  }

  List<Widget> _dockLayer(bool filterActive) {
    final width = MediaQuery.sizeOf(context).width;
    const dockTop = 10.0;
    final dockLeft =
        width - kDockRight - kDockWidth + (kDockWidth - kDockBtn) / 2;
    int slotOf(int i) {
      var n = 0;
      for (var k = 0; k < i; k++) {
        if (_dockMask & (1 << k) != 0) {
          n++;
        }
      }
      return n;
    }

    Widget btn(int i, WtsIcon icon, VoidCallback onTap, {bool dot = false}) {
      final a = _dockAnchors[i];
      return DockButton(
        anchor: a,
        scroll: _scroll,
        docked: _dockMask & a.bit != 0,
        slot: slotOf(i),
        dockLeft: dockLeft,
        dockTop: dockTop,
        topInset: 0,
        icon: icon,
        onTap: onTap,
        showDot: dot,
      );
    }

    return [
      Positioned(
        right: kDockRight,
        top: dockTop,
        child: DockCapsule(count: dockPopcount(_dockMask), slots: 2),
      ),
      btn(0, FeatureIcons.search, _openSearch),
      btn(1, FeatureIcons.filter, _openFilter, dot: filterActive),
    ];
  }

  void _toTop() {
    if (_scroll.hasClients) {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _vote(Post post, int direction) async {
    try {
      await ref
          .read(feedControllerProvider.notifier)
          .toggleVote(post, direction);
    } on PostException catch (e) {
      if (mounted) {
        _snack(e.message);
      }
    }
  }

  Future<void> _save(Post post) async {
    try {
      await ref.read(feedControllerProvider.notifier).toggleSave(post);
    } on PostException catch (e) {
      if (mounted) {
        _snack(e.message);
      }
    }
  }

  Future<void> _menu(Post post) => showPostActions(context, ref, post);

  Future<void> _compose() async {
    final custom = widget.onCompose;
    if (custom != null) {
      custom();
      return;
    }
    final created = await Navigator.of(
      context,
    ).push<Post>(MaterialPageRoute(builder: (_) => const PostFormScreen()));
    if (created != null && mounted) {
      _snack('Postingan terbit');
      _toTop();
    }
  }

  Future<void> _openFilter() async {
    final feed = ref.read(feedControllerProvider);
    final controller = ref.read(feedControllerProvider.notifier);
    final tags =
        ref.read(timelineTagsProvider).asData?.value ?? const <PostTag>[];
    final result = await showPostFilterSheet(
      context,
      tags: tags,
      current: PostFilterSelection(
        tagId: feed.tagId,
        sort: feed.sort,
        filter: feed.filter,
      ),
    );
    if (result != null && mounted) {
      await controller.applyAll(
        tagId: result.tagId,
        sort: result.sort,
        filter: result.filter,
      );
    }
  }

  Future<void> _editShortcuts() async {
    final tags =
        ref.read(timelineTagsProvider).asData?.value ?? const <PostTag>[];
    await showShortcutEditor(context, tags);
  }

  void _openSearch() {
    Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => const PostSearchScreen()));
  }

  void _open(Post post) {
    final cb = widget.onOpenPost;
    if (cb != null) {
      cb(post);
    } else {
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => PostDetailScreen(postId: post.id, initial: post),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final feed = ref.watch(feedControllerProvider);
    final controller = ref.read(feedControllerProvider.notifier);
    final activeCount = PostFilterSelection(
      tagId: feed.tagId,
      sort: feed.sort,
      filter: feed.filter,
    ).activeCount;

    // Memilih kategori dari tempat lain (ketuk tag) -> gulir ke atas.
    ref.listen<int?>(feedControllerProvider.select((s) => s.tagId), (
      prev,
      next,
    ) {
      if (prev != next) {
        _toTop();
      }
    });

    final List<Widget> body;
    switch (feed.status) {
      case FeedStatus.loading:
        body = [
          SliverList.separated(
            itemCount: 3,
            separatorBuilder: (_, _) => const SizedBox(height: 4),
            itemBuilder: (_, _) => const PostCardSkeleton(),
          ),
        ];
      case FeedStatus.error:
        body = [
          SliverToBoxAdapter(
            child: FeedError(
              message: feed.errorMessage ?? 'Terjadi kesalahan.',
              onRetry: controller.refresh,
            ),
          ),
        ];
      case FeedStatus.ready:
        if (feed.items.isEmpty) {
          body = [
            SliverToBoxAdapter(
              child: FeedEmpty(
                filtered: feed.tagId != null || feed.filter.isActive,
                onReset: controller.resetFilters,
              ),
            ),
          ];
        } else {
          body = [
            SliverList.separated(
              itemCount: feed.items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 4),
              itemBuilder: (context, i) {
                final post = feed.items[i];
                return PostCard(
                  key: ValueKey(post.id),
                  post: post,
                  onOpen: () => _open(post),
                  onComment: () => showPostCommentsSheet(context, post: post),
                  onAuthorTap: post.authorUsername == null
                      ? null
                      : () => openAuthorProfile(context, post.authorUsername!),
                  onTagTap: (tag) => openTagSearch(context, tag),
                  onVote: (dir) => _vote(post, dir),
                  onSave: () => _save(post),
                  onMenu: () => _menu(post),
                  onImageTap: (i) => showImageViewer(
                    context,
                    images: post.images,
                    initialIndex: i,
                    post: post,
                  ),
                );
              },
            ),
            SliverToBoxAdapter(
              child: _Footer(feed: feed, onRetry: controller.loadMore),
            ),
          ];
        }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => _measureDock());
    return ColoredBox(
      color: HomeColors.band,
      child: Stack(
        key: _stackKey,
        children: [
          // Semburat pastel di bagian atas, memudar ke warna latar.
          const Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 300,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFDDE4FA),
                    Color(0xFFEAE9F7),
                    HomeColors.band,
                  ],
                ),
              ),
            ),
          ),
          RefreshIndicator(
            onRefresh: controller.refresh,
            child: CustomScrollView(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: _Header(
                    onSearch: _openSearch,
                    onFilter: _openFilter,
                    activeFilters: activeCount,
                    anchors: _dockAnchors,
                  ),
                ),
                SliverToBoxAdapter(child: _TagRow(onMore: _editShortcuts)),
                ...body,
                SliverToBoxAdapter(child: SizedBox(height: navFabSpace(context))),
              ],
            ),
          ),
          // Dock vertikal di tepi kanan (tombol header yang berpindah).
          ..._dockLayer(activeCount > 0),
          Consumer(
            builder: (context, ref, _) {
              final navCollapsed = ref.watch(navCollapsedProvider);
              return AnimatedPositioned(
                duration: const Duration(milliseconds: 380),
                curve: Curves.easeInOutCubic,
                right: 16,
                bottom: navFabBottom(
                  context,
                  collapsed: navCollapsed,
                  fabSize: _fabSize,
                ),
                child: _ComposeFab(onTap: _compose),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ComposeFab extends StatelessWidget {
  const _ComposeFab({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Buat postingan',
      child: Material(
        color: HomeColors.blue,
        shape: const CircleBorder(),
        elevation: 8,
        shadowColor: HomeColors.blue.withValues(alpha: 0.5),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: const SizedBox(
            width: _fabSize,
            height: _fabSize,
            child: WIcon(Icons.add_rounded, size: 28, color: Colors.white),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.onSearch,
    required this.onFilter,
    required this.activeFilters,
    required this.anchors,
  });

  final VoidCallback onSearch;
  final VoidCallback onFilter;
  final int activeFilters;
  final List<DockAnchor> anchors;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        children: [
          Image.asset(
            HomeAssets.logo,
            width: 40,
            height: 40,
            errorBuilder: (c, e, s) => const WIcon(
              Icons.shopping_bag_rounded,
              size: 36,
              color: HomeColors.blue,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Want to Share',
              style: HomeText.s(18, weight: FontWeight.w700),
            ),
          ),
          DockAnchorBox(
            anchor: anchors[0],
            child: RoundIconButton(
              icon: FeatureIcons.search,
              size: 44,
              onTap: onSearch,
              tooltip: 'Cari',
            ),
          ),
          const SizedBox(width: 12),
          DockAnchorBox(
            anchor: anchors[1],
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                RoundIconButton(
                  icon: FeatureIcons.filter,
                  size: 44,
                  onTap: onFilter,
                  tooltip: 'Filter',
                ),
                if (activeFilters > 0)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: IgnorePointer(
                      child: Container(
                        width: 20,
                        height: 20,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: HomeColors.blue,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '$activeFilters',
                          key: const ValueKey('filter_badge'),
                          style: HomeText.s(
                            11,
                            weight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Baris kategori pintasan: Semua, kategori pilihan (bawaan WTB, Kuesioner,
/// Informasi), lalu tombol "+" untuk menambah/melepas pintasan.
class _TagRow extends ConsumerWidget {
  const _TagRow({required this.onMore});

  final VoidCallback onMore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allTags =
        ref.watch(timelineTagsProvider).asData?.value ?? const <PostTag>[];
    final slugs = ref.watch(homeShortcutsProvider);
    final selected = ref.watch(feedControllerProvider.select((s) => s.tagId));
    final controller = ref.read(feedControllerProvider.notifier);

    final shortcuts = <PostTag>[
      for (final slug in slugs)
        for (final t in allTags)
          if (t.slug == slug) t,
    ];
    // Kategori yang sedang dipilih tetapi bukan pintasan tetap ditampilkan.
    final extra = selected == null || shortcuts.any((t) => t.id == selected)
        ? null
        : allTags.where((t) => t.id == selected).firstOrNull;

return SizedBox(
      height: 62,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 14),
        children: [
          _TopChip(
            label: 'Semua',
            selected: selected == null,
            onTap: () => controller.selectTag(null),
          ),
          for (final t in [...shortcuts, ?extra]) ...[
            const SizedBox(width: 6),
            _TopChip(
              label: t.name,
              selected: selected == t.id,
              onTap: () => controller.selectTag(t.id),
            ),
          ],
          const SizedBox(width: 6),
          _TopChip(
            icon: Icons.add_rounded,
            label: '',
            selected: false,
            onTap: onMore,
          ),
        ],
      ),
    );
  }
}

class _TopChip extends StatelessWidget {
  const _TopChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: icon != null ? 'Atur kategori pintasan' : label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? HomeColors.blueDeep
                : Colors.white.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(100),
            border: selected
                ? null
                : Border.all(color: const Color(0xFFD9DEEC), width: 1),
          ),
          child: icon != null
              ? WIcon(icon, size: 22, color: HomeColors.ink)
              : Text(
                  label,
                  style: HomeText.s(
                    14,
                    weight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected ? Colors.white : HomeColors.ink,
                  ),
                ),
        ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.feed, required this.onRetry});

  final FeedState feed;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    Widget child;
    if (feed.loadingMore) {
      child = const SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(strokeWidth: 2.4),
      );
    } else if (feed.loadMoreFailed) {
      child = TextButton(
        onPressed: onRetry,
        child: const Text('Gagal memuat. Coba lagi'),
      );
    } else if (!feed.hasMore) {
      child = Text(
        'Kamu sudah sampai ujung',
        style: HomeText.s(13, color: HomeColors.muted),
      );
    } else {
      child = const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Center(child: child),
    );
  }
}