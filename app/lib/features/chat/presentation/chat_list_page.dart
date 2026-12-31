import 'dart:async';
import 'package:wts/core/theme/dark_palette.dart';
import 'package:wts/shared/widgets/swipe_segmented.dart';
import 'package:wts/shared/widgets/wts_header.dart';
import 'package:wts/shared/widgets/wts_fab.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wts/core/router/nav_collapse.dart';
import 'package:wts/core/session/session.dart';
import 'package:wts/core/utils/guard.dart';
import 'package:wts/features/chat/domain/chat_models.dart';
import 'package:wts/features/chat/presentation/chat_list_providers.dart';
import 'package:wts/features/chat/presentation/chat_ui.dart';
import 'package:wts/features/chat/presentation/dm_providers.dart';
import 'package:wts/features/chat/presentation/market_chat_providers.dart';
import 'package:wts/shared/models/app_user.dart';
import 'package:wts/shared/widgets/app_icons.dart';
import 'package:wts/shared/widgets/common_widgets.dart';
import 'package:wts/core/l10n/tr_text.dart';

enum _Filter { all, dm, market }

class ChatListPage extends ConsumerStatefulWidget {
  const ChatListPage({super.key});

  @override
  ConsumerState<ChatListPage> createState() => _ChatListPageState();
}

class _ChatListPageState extends ConsumerState<ChatListPage> {
  _Filter _filter = _Filter.all;
  bool _searching = false;
  String _query = '';
  final _searchController = TextEditingController();
  final _pages = PageController();

  @override
  void dispose() {
    _pages.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _openSearch() => setState(() => _searching = true);

  void _closeSearch() {
    _searchController.clear();
    setState(() {
      _searching = false;
      _query = '';
    });
  }

  void _open(ChatListItem item) {
    context.push(
      item.kind == ChatKind.market
          ? '/chat/market/${item.id}'
          : '/chat/dm/${item.id}',
    );
  }

  Future<void> _newDm() async {
    final userId = await showChatSheet<String>(
      context,
      builder: (_) => const _ContactPickerSheet(),
    );
    if (userId == null || !mounted) return;
    final id = await guarded(
      context,
      () => ref.read(dmRepositoryProvider).startDm(userId),
    );
    if (id != null && mounted) context.push('/chat/dm/$id');
  }

  /// Geser daftar ke bawah -> navigasi bawah mengecil; geser balik -> muncul.
  bool _onScroll(UserScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    final nav = ref.read(navCollapsedProvider.notifier);
    if (n.direction == ScrollDirection.reverse) {
      nav.set(true);
    } else if (n.direction == ScrollDirection.forward) {
      nav.set(false);
    }
    return false;
  }

  List<ChatListItem> _rows(List<ChatListItem> source, _Filter filter) {
    final q = _query.trim().toLowerCase();
    return source.where((i) {
      if (q.isNotEmpty &&
          !i.title.toLowerCase().contains(q) &&
          !i.subtitle.toLowerCase().contains(q)) {
        return false;
      }
      switch (filter) {
        case _Filter.all:
          return true;
        case _Filter.dm:
          return i.kind == ChatKind.dm;
        case _Filter.market:
          return i.kind == ChatKind.market;
      }
    }).toList();
  }

  Widget _buildPage(AsyncValue<List<ChatListItem>> async, _Filter filter) {
    return async.when(
      loading: () => ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
        itemCount: 6,
        separatorBuilder: (context, i) => const SizedBox(height: 16),
        itemBuilder: (context, i) => const SkeletonBox(height: 56, radius: 16),
      ),
      error: (e, _) => Padding(
        padding: EdgeInsets.only(bottom: navSpace(context)),
        child: ErrorState(
          onRetry: () {
            ref.invalidate(dmConversationsProvider);
            ref.invalidate(marketChatsProvider);
          },
        ),
      ),
      data: (items) {
        final rows = _rows(items, filter);
        if (rows.isEmpty) {
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.only(bottom: navFabSpace(context)),
            children: [
              const SizedBox(height: 60),
              _query.trim().isNotEmpty
                  ? const EmptyState(
                      icon: FeatureIcons.search,
                      mascot: EmptyMascots.search,
                      title: 'Tidak ada hasil',
                      message: 'Coba kata kunci lain atau ubah filter.',
                    )
                  : const EmptyState(
                      icon: FeatureIcons.chat,
                      mascot: EmptyMascots.noChats,
                      title: 'Belum ada percakapan',
                      message: 'Mulai chat dari produk di Market atau tekan tombol pensil.',
                    ),
            ],
          );
        }
        return ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.only(
            top: 6,
            bottom: navFabSpace(context, fabSize: kNavCircle),
          ),
          itemCount: rows.length,
          separatorBuilder: (context, i) =>
              Divider(height: 1, thickness: 1, color: ChatColors.line.lineTone),
          itemBuilder: (context, i) =>
              _ChatTile(item: rows[i], onTap: () => _open(rows[i])),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(chatListProvider);
    final collapsed = ref.watch(navCollapsedProvider);

    return ChatScaffold(
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: _searching
                      ? Padding(
                          key: const ValueKey('search'),
                          padding: kWtsHeaderPadding,
                          child: Row(
                            children: [
                              Expanded(
                                child: Container(
                                  height: kWtsHeaderHeight,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.surfaceTone,
                                    borderRadius: BorderRadius.circular(26),
                                    border: Border.all(
                                      color: Color(0xFFDDE3F3).lineTone,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      AppIcon(
                                        FeatureIcons.search,
                                        size: 22,
                                        color: ChatColors.muted.textTone,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: TextField(
                                          controller: _searchController,
                                          autofocus: true,
                                          textInputAction:
                                              TextInputAction.search,
                                          onChanged: (v) =>
                                              setState(() => _query = v),
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: ChatColors.ink.textTone,
                                          ),
                                          decoration: InputDecoration.collapsed(
                                            hintText: 'Cari percakapan',
                                            hintStyle: TextStyle(
                                              fontSize: 13,
                                              color: ChatColors.hint.textTone,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              WtsHeaderButton(
                                icon: Icons.close_rounded,
                                label: 'Tutup pencarian',
                                onTap: _closeSearch,
                              ),
                            ],
                          ),
                        )
                      : Padding(
                          key: const ValueKey('title'),
                          padding: kWtsHeaderPadding,
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Chat',
                                  style: wtsTitleStyle(ChatColors.ink),
                                ),
                              ),
                              WtsHeaderButton(
                                icon: Icons.search_rounded,
                                label: 'Cari',
                                onTap: _openSearch,
                              ),
                            ],
                          ),
                        ),
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SwipeSegmented(
                    listenable: _pages,
                    position: () => _pages.hasClients && _pages.page != null
                        ? _pages.page!
                        : _filter.index.toDouble(),
                    labels: const ['Semua', 'Pribadi', 'Market'],
                    onChanged: (i) => _pages.animateToPage(
                      i,
                      duration: const Duration(milliseconds: 320),
                      curve: Curves.easeOutCubic,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: Colors.white.surfaceTone,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(32),
                      ),
                      border: Border(
                        top: BorderSide(color: Color(0xFFE3E9F7).lineTone),
                        left: BorderSide(color: Color(0xFFE3E9F7).lineTone),
                        right: BorderSide(color: Color(0xFFE3E9F7).lineTone),
                      ),
                    ),
                    child: NotificationListener<UserScrollNotification>(
                      onNotification: _onScroll,
                      child: PageView(
                        controller: _pages,
                        onPageChanged: (i) =>
                            setState(() => _filter = _Filter.values[i]),
                        children: [
                          for (final f in _Filter.values) _buildPage(async, f),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // FAB tulis pesan: di atas kapsul navigasi saat penuh, lalu turun
          // sejajar lingkaran (digambar MainShell) saat navigasi menyusut.
          WtsFab(
            icon: FeatureIcons.squareEdit,
            label: 'Pesan baru',
            collapsed: collapsed,
            onTap: _newDm,
          ),
        ],
      ),
    );
  }
}

class _ChatTile extends StatelessWidget {
  const _ChatTile({required this.item, required this.onTap});

  final ChatListItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final user = userById(item.userId);
    final unread = item.unread > 0;
    final isMarket = item.kind == ChatKind.market;
    final roleTone = item.role == 'Penjual' ? ChatTone.info : ChatTone.danger;
    final rc = toneColors(roleTone);
    final sc = toneColors(item.statusTone);
    final wc = toneColors(ChatTone.warning);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ChatAvatar(user: user, size: 48, showOnline: true),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: ChatColors.ink.textTone,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        chatListTime(item.time),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color:
                              (unread
                                      ? ChatColors.blue.textTone
                                      : ChatColors.muted.textTone)
                                  .textTone,
                        ),
                      ),
                    ],
                  ),
                  if (isMarket || item.isRequest) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (isMarket && item.role != null)
                          ChatPill(
                            label: item.role!,
                            background: rc.bg,
                            foreground: rc.fg,
                          ),
                        if (isMarket && item.statusLabel != null)
                          ChatPill(
                            label: item.statusLabel!,
                            background: sc.bg,
                            foreground: sc.fg,
                          ),
                        if (item.isRequest)
                          ChatPill(
                            label: 'Permintaan pesan',
                            background: wc.bg,
                            foreground: wc.fg,
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.typing ? 'Sedang mengetik...' : item.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: unread && !item.typing
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color:
                                (item.typing
                                        ? ChatColors.blue.textTone
                                        : (unread
                                              ? ChatColors.ink.textTone
                                              : ChatColors.text2.textTone))
                                    .textTone,
                          ),
                        ),
                      ),
                      if (unread) ...[
                        const SizedBox(width: 8),
                        Container(
                          constraints: const BoxConstraints(minWidth: 24),
                          height: 24,
                          padding: const EdgeInsets.symmetric(horizontal: 7),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: ChatColors.segBlue.surfaceTone,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            item.unread > 99 ? '99+' : '${item.unread}',
                            style: TextStyle(
                              color: Colors.white.textTone,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              height: 1.1,
                            ),
                          ),
                        ),
                      ] else if (item.lastFromMe) ...[
                        const SizedBox(width: 8),
                        AppIcon(
                          FeatureIcons.checkAll,
                          size: 20,
                          color: item.lastRead
                              ? ChatColors.blue.textTone
                              : Color(0xFF7C879B).textTone,
                        ),
                      ],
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

class _ContactPickerSheet extends ConsumerStatefulWidget {
  const _ContactPickerSheet();

  @override
  ConsumerState<_ContactPickerSheet> createState() =>
      _ContactPickerSheetState();
}

class _ContactPickerSheetState extends ConsumerState<_ContactPickerSheet> {
  final _controller = TextEditingController();
  Timer? _debounce;
  List<AppUser>? _users;
  Object? _error;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _search('');
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => _search(q));
  }

  Future<void> _search(String q) async {
    final ticket = ++_request;
    try {
      final list = await ref.read(dmRepositoryProvider).searchUsers(q);
      if (!mounted || ticket != _request) return;
      setState(() {
        _users = list;
        _error = null;
      });
    } catch (e) {
      if (!mounted || ticket != _request) return;
      setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final meId = ref.watch(currentUserIdProvider);
    final users = (_users ?? const <AppUser>[])
        .where((u) => u.id != meId)
        .toList();
    return ChatSheetFrame(
      title: 'Kirim pesan baru',
      subtitle: 'Cari username lalu pilih orang yang ingin kamu ajak chat.',
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _controller,
              onChanged: _onChanged,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Cari username',
                prefixIcon: Icon(Icons.search),
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            if (_error != null)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Gagal memuat pengguna. Coba lagi.'),
              )
            else if (_users == null)
              const Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(),
              )
            else if (users.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Tidak ada pengguna yang cocok.'),
              )
            else
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      for (final u in users)
                        InkWell(
                          onTap: () => Navigator.of(context).pop(u.id),
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                ChatAvatar(user: u, size: 44),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        u.name,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: ChatColors.ink,
                                        ),
                                      ),
                                      Text(
                                        '@${u.username}',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: ChatColors.muted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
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
