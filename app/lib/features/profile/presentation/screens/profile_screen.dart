import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../auth/data/auth_repository.dart';
import '../../../auth/domain/user_profile.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../chat/presentation/open_dm.dart';
import '../../../market/presentation/profile_products_section.dart';
import '../../../moderation/domain/report.dart';
import '../../../moderation/presentation/moderation_tools_flow.dart';
import '../../../moderation/presentation/widgets/report_sheet.dart';
import '../../../timeline/data/post_repository.dart';
import '../../../timeline/domain/post.dart';
import '../../../timeline/presentation/providers/feed_providers.dart';
import '../../../timeline/presentation/screens/post_detail_screen.dart';
import '../../../timeline/presentation/widgets/post_actions.dart';
import '../../data/block_repository.dart';
import '../../data/profile_repository.dart';
import '../../domain/public_profile.dart';
import '../providers/profile_providers.dart';
import '../../../../core/router/nav_collapse.dart';
import '../widgets/avatar_picker.dart';
import '../widgets/banner_picker.dart';
import '../widgets/profile_content.dart';
import '../widgets/profile_header.dart';
import '../widgets/profile_tab_bar.dart';
import '../../../../shared/widgets/app_ui.dart';
import '../widgets/share_profile_sheet.dart';
import 'edit_profile_screen.dart';
import 'saved_posts_screen.dart';
import 'settings_screen.dart';

class _TabData {
  _TabData({this.loading = false});

  final List<Post> items = [];
  bool loading;
  bool hasMore = true;
  bool loaded = false;
  String? error;
  int generation = 0;
}

/// Layar Profil. Tanpa [username] = profil sendiri (isi tab Profil, ada kartu
/// Tersimpan dan aksi ubah). Dengan [username] = profil orang lain ([showBack]
/// bila dibuka sebagai layar sendiri).
///
/// Sampul gradien menempel di tepi atas layar. Jika dipasang di dalam
/// `SafeArea` pembungkus tab, ubah menjadi `SafeArea(top: false, bottom: false)`.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({
    super.key,
    this.username,
    this.showBack = false,
    this.onOpenMarket,
    this.onOpenTransactions,
    this.onOpenChat,
  });

  final String? username;
  final bool showBack;

  /// Dipanggil saat "Favorit" diketuk. Sambungkan ke tab Market di shell
  /// (mis. `() => setState(() => _index = 1)`). Tanpa ini, tampil keterangan
  /// bahwa Market belum tersedia.
  final VoidCallback? onOpenMarket;

  /// Dipanggil saat "Transaksi aktif" diketuk (barangmu yang ada penawaran dan
  /// barang yang kamu beli). Tanpa ini, tampil keterangan bahwa fiturnya belum
  /// tersedia.
  final VoidCallback? onOpenTransactions;

  /// Dipanggil saat tombol Chat di profil orang lain diketuk (argumen: username).
  final ValueChanged<String>? onOpenChat;

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final ScrollController _scroll = ScrollController();
  final Map<ProfileTab, _TabData> _data = {
    ProfileTab.posts: _TabData(loading: true),
  };
  late ProfileTab _tab;
  int? _savedCount;
  bool _savedHasMore = false;

  UserProfile? get _me => ref.read(authControllerProvider).user;
  String? get _username => widget.username ?? _me?.username;
  bool get _isOwn =>
      widget.username == null || widget.username == _me?.username;

  @override
  void initState() {
    super.initState();
    _tab = ProfileTab.posts;
    _scroll.addListener(_onScroll);
    _fetch(ProfileTab.posts, reset: true, rebuild: false);
    if (_isOwn) {
      _loadSavedCount();
    }
  }

  /// Hanya untuk angka di kartu Tersimpan; daftar lengkapnya di layar Tersimpan.
  Future<void> _loadSavedCount() async {
    try {
      final page = await ref.read(postRepositoryProvider).fetchSaved();
      if (mounted) {
        setState(() {
          _savedCount = page.items.length;
          _savedHasMore = page.hasMore;
        });
      }
    } on PostException {
      // Biarkan angka kosong; layar Tersimpan menampilkan galatnya sendiri.
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) {
      return;
    }
    if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 600) {
      _fetch(_tab);
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<FeedPage> _page(ProfileTab tab, int offset) {
    final repo = ref.read(postRepositoryProvider);
    return repo.fetchByAuthor(username: _username ?? '', offset: offset);
  }

  /// Muat halaman berikutnya ([reset] = dari awal). Halaman lanjutan hanya
  /// dimuat setelah halaman pertama berhasil.
  Future<void> _fetch(
    ProfileTab tab, {
    bool reset = false,
    bool rebuild = true,
  }) async {
    final data = _data[tab];
    if (data == null) {
      return;
    }
    if (!reset && (data.loading || !data.hasMore || !data.loaded)) {
      return;
    }
    final gen = ++data.generation;
    data.loading = true;
    data.error = null;
    if (rebuild) {
      setState(() {});
    }
    try {
      final page = await _page(tab, reset ? 0 : data.items.length);
      if (!mounted || gen != data.generation) {
        return;
      }
      setState(() {
        if (reset) {
          data.items.clear();
        }
        data.items.addAll(page.items);
        data.hasMore = page.hasMore;
        data.loaded = true;
        data.loading = false;
      });
    } on PostException catch (e) {
      if (mounted && gen == data.generation) {
        setState(() {
          data.error = e.message;
          data.loading = false;
        });
      }
    }
  }

  void _selectTab(ProfileTab tab) {
    if (tab == _tab) {
      return;
    }
    setState(() => _tab = tab);
    final data = _data[tab];
    if (data != null && !data.loaded && !data.loading) {
      _fetch(tab, reset: true);
    }
  }

  Future<void> _refresh() async {
    ref.invalidate(publicProfileProvider);
    if (_isOwn) {
      _loadSavedCount();
    }
    await _fetch(ProfileTab.posts, reset: true);
  }

  // ----- aksi pada kartu -----

  void _replace(Post updated) {
    setState(() {
      final list = _data[ProfileTab.posts]!.items;
      final i = list.indexWhere((p) => p.id == updated.id);
      if (i >= 0) {
        list[i] = updated;
      }
    });
  }

  void _remove(String postId) {
    setState(() {
      for (final data in _data.values) {
        data.items.removeWhere((p) => p.id == postId);
      }
    });
    if (_isOwn) {
      _loadSavedCount();
    }
  }

  Future<void> _menu(Post post) async {
    final result = await showPostActions(context, ref, post);
    if (!mounted) {
      return;
    }
    switch (result.outcome) {
      case PostActionOutcome.deleted:
        _remove(post.id);
      case PostActionOutcome.edited:
      case PostActionOutcome.closed:
        if (result.post != null) {
          _replace(result.post!);
        }
      case PostActionOutcome.reported:
      case PostActionOutcome.none:
        break;
    }
  }

  Future<void> _open(Post post) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PostDetailScreen(postId: post.id, initial: post),
      ),
    );
    if (!mounted) {
      return;
    }
    try {
      final fresh = await ref.read(postRepositoryProvider).getPost(post.id);
      if (mounted) {
        _replace(fresh);
      }
    } on PostException catch (e) {
      if (mounted && e.code == 'not_found') {
        _remove(post.id);
      }
    }
  }

  // ----- aksi profil sendiri -----

  Future<void> _editInfo() async {
    final saved = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const EditProfileScreen()));
    if (saved == true && mounted) {
      _snack('Profil diperbarui');
      _afterProfileChanged();
    }
  }

  /// Nama/foto penulis tampil di setiap kartu; muat ulang daftar yang tersimpan.
  void _afterProfileChanged() {
    ref.read(feedControllerProvider.notifier).refresh();
    _fetch(ProfileTab.posts, reset: true);
  }

  Future<void> _setPhoto() async {
    final me = _me;
    if (me == null) {
      return;
    }
    final pick = await pickAvatar(context, canRemove: me.avatarPath != null);
    if (pick == null || !mounted) {
      return;
    }
    try {
      await ref
          .read(authControllerProvider.notifier)
          .updateProfile(
            username: me.username,
            prodiId: me.prodiId,
            bio: me.bio,
            avatarPath: pick.path,
          );
      if (mounted) {
        _snack(
          pick.path == null ? 'Foto profil dihapus' : 'Foto profil diperbarui',
        );
        _afterProfileChanged();
      }
    } on AuthException catch (e) {
      if (mounted) {
        _snack(e.message);
      }
    }
  }

  Future<void> _setBanner() async {
    final me = _me;
    if (me == null) {
      return;
    }
    final pick = await pickBanner(context, canRemove: me.bannerPath != null);
    if (pick == null || !mounted) {
      return;
    }
    try {
      await ref.read(authControllerProvider.notifier).setBanner(pick.path);
      if (mounted) {
        _snack(pick.path == null ? 'Sampul dihapus' : 'Sampul diperbarui');
      }
    } on AuthException catch (e) {
      if (mounted) {
        _snack(e.message);
      }
    }
  }

  void _openSettings() {
    Navigator.of(context)
        .push<void>(MaterialPageRoute(builder: (_) => const SettingsScreen()));
  }

  Future<void> _openSaved() async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => const SavedPostsScreen()));
    if (mounted) {
      _loadSavedCount();
    }
  }

  /// "Favorit": halaman Favorit di Market.
  void _openMarket() {
    final open = widget.onOpenMarket;
    if (open != null) {
      open();
    } else {
      context.push('/market/favorites');
    }
  }

  /// Transaksi aktif: barangmu yang ada penawaran + barang yang kamu beli.
  void _openTransactions() {
    final open = widget.onOpenTransactions;
    if (open != null) {
      open();
    } else {
      context.push('/market/transactions');
    }
  }

  void _openChat() {
    final open = widget.onOpenChat;
    if (open != null) {
      open(_username ?? '');
    } else {
      openDirectMessage(context, _username ?? '');
    }
  }

  Future<void> _toggleBlock(bool blockedNow) async {
    final name = _username ?? '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          blockedNow ? 'Buka blokir @$name?' : 'Blokir @$name?',
        ),
        content: Text(
          blockedNow
              ? 'Kalian bisa saling melihat postingan dan chat lagi.'
              : 'Kalian tidak akan saling melihat postingan, produk, atau '
                    'chat. Kamu bisa membuka blokir dari Pengaturan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(blockedNow ? 'Buka blokir' : 'Blokir'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) {
      return;
    }
    try {
      final repo = ref.read(blockRepositoryProvider);
      if (blockedNow) {
        await repo.unblock(name);
      } else {
        await repo.block(name);
      }
      ref.invalidate(blockedUsersProvider);
      if (mounted) {
        _snack(blockedNow ? 'Blokir dibuka' : '@$name diblokir');
      }
    } on BlockException catch (e) {
      if (mounted) {
        _snack(e.message);
      }
    }
  }

  Future<void> _reportUser() async {
    final sent = await showReportSheet(
      context,
      target: ReportTarget.user,
      targetId: _username ?? '',
    );
    if (sent && mounted) {
      showReportSentSnack(context);
    }
  }

  // ----- tampilan -----

  PublicProfile _ownProfile(UserProfile me) => PublicProfile(
    username: me.username,
    displayName: me.displayName,
    angkatan: me.angkatan,
    isOfficial: me.isOfficial,
    role: me.role,
    joinedAt: me.createdAt,
    prodiName: me.prodiName,
    bio: me.bio,
    avatarPath: me.avatarPath,
    bannerPath: me.bannerPath,
  );

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(authControllerProvider.select((s) => s.user));
    final own = _isOwn;

    final Widget content;
    if (own) {
      content = me == null
          ? const Center(child: Text('Silakan masuk dulu'))
          : _list(_ownProfile(me), own: true);
    } else {
      final async = ref.watch(publicProfileProvider(widget.username!));
      content = async.when(
        data: (p) => _list(p, own: false),
        loading: () =>
            const Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
        error: (e, _) => SafeArea(child: ProfileNotice(
          icon: Icons.person_off_outlined,
          title: e is ProfileException && e.code == 'not_found'
              ? 'Pengguna tidak ditemukan'
              : 'Profil gagal dimuat',
          message: e is ProfileException ? e.message : 'Coba lagi nanti.',
          actionLabel: 'Coba lagi',
          onAction: () =>
              ref.invalidate(publicProfileProvider(widget.username!)),
        )),
      );
    }

    if (!widget.showBack) {
      return ColoredBox(color: Colors.white, child: content);
    }
    // Tombol kembali dan laporkan ada di sampul header.
    return Scaffold(backgroundColor: Colors.white, body: content);
  }

  Widget _list(PublicProfile profile, {required bool own}) {
    const tabs = ProfileTab.values;
    final posts = _data[ProfileTab.posts]!;
    final postCountLabel = posts.loaded
        ? '${posts.items.length}${posts.hasMore ? '+' : ''}'
        : null;
    final savedCountLabel = _savedCount == null
        ? null
        : '$_savedCount${_savedHasMore ? '+' : ''} postingan';

    return NavCollapseOnScroll(
      child: RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.only(
          bottom: widget.showBack ? 24 : navSpace(context),
        ),
        children: [
          ProfileHeader(
            profile: profile,
            isOwn: own,
            showBack: widget.showBack,
            postCountLabel: postCountLabel,
            savedCountLabel: savedCountLabel,
            onBack: () => Navigator.of(context).maybePop(),
            onSetPhoto: _setPhoto,
            onSetBanner: _setBanner,
            onEditInfo: _editInfo,
            onSettings: _openSettings,
            onShare: () => showShareProfileSheet(context, profile: profile),
            onReport: _reportUser,
            onBlock: own
                ? null
                : () => _toggleBlock(
                    ref
                            .read(blockedUsersProvider)
                            .asData
                            ?.value
                            .any((b) => b.username == _username) ??
                        false,
                  ),
            isBlocked: own
                ? false
                : (ref
                          .watch(blockedUsersProvider)
                          .asData
                          ?.value
                          .any((b) => b.username == profile.username) ??
                      false),
            onModerate: (!own && (_me?.isModerator ?? false))
                ? () => showUserModerationTools(
                    context,
                    ref,
                    username: profile.username,
                  )
                : null,
            onChat: _openChat,
            onSaved: _openSaved,
            onTransactions: _openTransactions,
            onFavorites: _openMarket,
          ),
          ProfileTabBar(tabs: tabs, current: _tab, onChanged: _selectTab),
          ..._body(profile, own: own),
        ],
      ),
    ),
    );
  }

  List<Widget> _body(PublicProfile profile, {required bool own}) {
    switch (_tab) {
      case ProfileTab.comments:
        return [
          ProfileNotice(
            icon: Icons.chat_bubble_outline_rounded,
            title: 'Belum ada komentar',
            message: own
                ? 'Riwayat komentarmu akan tampil di sini.'
                : 'Riwayat komentar @${profile.username} akan tampil di sini.',
          ),
        ];
      case ProfileTab.market:
        return [
          ProfileProductsSection(username: profile.username, own: own),
        ];
      case ProfileTab.posts:
        return _postRows(profile, own: own);
    }
  }

  List<Widget> _postRows(PublicProfile profile, {required bool own}) {
    final data = _data[ProfileTab.posts]!;
    if (data.error != null && data.items.isEmpty) {
      return [
        ProfileNotice(
          icon: Icons.cloud_off_rounded,
          title: 'Gagal memuat',
          message: data.error!,
          actionLabel: 'Coba lagi',
          onAction: () => _fetch(ProfileTab.posts, reset: true),
        ),
      ];
    }
    if (data.loading && data.items.isEmpty) {
      return const [
        Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
        ),
      ];
    }
    if (data.items.isEmpty) {
      return [
        ProfileNotice(
          icon: Icons.forum_outlined,
          title: 'Belum ada postingan',
          message: own
              ? 'Postinganmu akan tampil di sini.'
              : '@${profile.username} belum memposting apa pun.',
        ),
      ];
    }
    return [
      for (final post in data.items)
        ProfilePostRow(
          post: post,
          onTap: () => _open(post),
          onMenu: () => _menu(post),
        ),
      if (data.loading)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
        )
      else if (data.error != null)
        Center(
          child: TextButton(
            onPressed: () => _fetch(ProfileTab.posts),
            child: const Text('Gagal memuat lagi. Coba lagi'),
          ),
        ),
    ];
  }
}
