import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/utils/format.dart';
import '../../../timeline/data/post_repository.dart';
import '../../../timeline/domain/post.dart';
import '../../../timeline/presentation/providers/feed_providers.dart';
import '../../../timeline/presentation/screens/post_detail_screen.dart';
import '../widgets/profile_content.dart';
import '../../../../shared/widgets/app_ui.dart';
import '../../../../shared/widgets/app_icons.dart';
import '../../../../shared/widgets/glass_sheet.dart';
import 'package:wts/core/l10n/tr_text.dart';
import 'package:go_router/go_router.dart';
import 'package:wts/shared/widgets/common_widgets.dart' show EmptyMascots;

/// Postingan yang disimpan. Dibuka dari kartu "Tersimpan" di profil (satu-satunya
/// pintu; sebelumnya tab Saved). Logika muat/simpan sama dengan tab Saved lama.
class SavedPostsScreen extends ConsumerStatefulWidget {
  const SavedPostsScreen({super.key});

  @override
  ConsumerState<SavedPostsScreen> createState() => _SavedPostsScreenState();
}

class _SavedPostsScreenState extends ConsumerState<SavedPostsScreen> {
  static const Color _headerBg = Colors.white;

  final ScrollController _scroll = ScrollController();
  final TextEditingController _query = TextEditingController();
  final List<Post> _items = [];
  bool _loading = true;
  bool _hasMore = true;
  bool _loaded = false;
  String? _error;
  int _generation = 0;

  String? _tag; // null = Semua
  bool _searching = false;
  bool _newestFirst = true;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _fetch(reset: true, rebuild: false);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _query.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) {
      return;
    }
    if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 600) {
      _fetch();
    }
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(glassSnackBar(message));
  }

  /// Muat halaman berikutnya ([reset] = dari awal). Halaman lanjutan hanya
  /// dimuat setelah halaman pertama berhasil.
  Future<void> _fetch({bool reset = false, bool rebuild = true}) async {
    if (!reset && (_loading || !_hasMore || !_loaded)) {
      return;
    }
    final gen = ++_generation;
    _loading = true;
    _error = null;
    if (rebuild) {
      setState(() {});
    }
    try {
      final page = await ref
          .read(postRepositoryProvider)
          .fetchSaved(offset: reset ? 0 : _items.length);
      if (!mounted || gen != _generation) {
        return;
      }
      setState(() {
        if (reset) {
          _items.clear();
        }
        _items.addAll(page.items);
        _hasMore = page.hasMore;
        _loaded = true;
        _loading = false;
        _fixTag();
      });
    } on PostException catch (e) {
      if (mounted && gen == _generation) {
        setState(() {
          _error = e.message;
          _loading = false;
        });
      }
    }
  }

  Future<void> _unsave(Post post) async {
    try {
      final updated = await ref
          .read(feedControllerProvider.notifier)
          .toggleSave(post);
      if (!mounted) {
        return;
      }
      setState(() {
        final i = _items.indexWhere((p) => p.id == post.id);
        if (i >= 0) {
          if (updated.isSaved) {
            _items[i] = updated;
          } else {
            _items.removeAt(i);
          }
        }
        _fixTag();
      });
    } on PostException catch (e) {
      if (mounted) {
        _snack(e.message);
      }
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
      if (!mounted) {
        return;
      }
      setState(() {
        final i = _items.indexWhere((p) => p.id == fresh.id);
        if (i >= 0) {
          if (fresh.isSaved) {
            _items[i] = fresh;
          } else {
            _items.removeAt(i);
          }
        }
        _fixTag();
      });
    } on PostException catch (e) {
      if (mounted && e.code == 'not_found') {
        setState(() => _items.removeWhere((p) => p.id == post.id));
      }
    }
  }

  String? _tagOf(Post p) => p.tags.isEmpty ? null : p.tags.first.name;

  /// Chip kategori yang sudah kosong tidak boleh tertinggal terpilih.
  void _fixTag() {
    if (_tag != null && !_items.any((p) => _tagOf(p) == _tag)) {
      _tag = null;
    }
  }

  List<String> get _tagChoices {
    final seen = <String>[];
    for (final p in _items) {
      final t = _tagOf(p);
      if (t != null && !seen.contains(t)) {
        seen.add(t);
      }
    }
    return seen;
  }

  List<Post> get _visible {
    final q = _query.text.trim().toLowerCase();
    return [
      for (final p in _items)
        if ((_tag == null || _tagOf(p) == _tag) &&
            (q.isEmpty || postHeadline(p).toLowerCase().contains(q)))
          p,
    ];
  }

  int _countOf(String? tag) =>
      _items.where((p) => tag == null || _tagOf(p) == tag).length;

  String _savedLabel(Post p) {
    final now = DateTime.now();
    final d = DateTime(now.year, now.month, now.day)
        .difference(DateTime(p.createdAt.year, p.createdAt.month, p.createdAt.day))
        .inDays;
    if (d <= 0) return 'Disimpan hari ini';
    if (d == 1) return 'Disimpan kemarin';
    return 'Disimpan $d hari lalu';
  }

  @override
  Widget build(BuildContext context) {
    return ProfileScaffold(
      title: 'Tersimpan',
      centerTitle: true,
      headerColor: _headerBg,
      trailing: CircleIconButton(
        icon: _searching ? Icons.close_rounded : Icons.search_rounded,
        tooltip: _searching ? 'Tutup pencarian' : 'Cari',
        onTap: () => setState(() {
          _searching = !_searching;
          if (!_searching) {
            _query.clear();
          }
        }),
      ),
      body: Column(
        children: [
          Container(
            color: _headerBg,
            padding: const EdgeInsets.fromLTRB(16, 4, 0, 10),
            child: Column(
              children: [
                if (_searching)
                  Padding(
                    padding: const EdgeInsets.only(right: 16, bottom: 12),
                    child: TextField(
                      controller: _query,
                      autofocus: true,
                      onChanged: (_) => setState(() {}),
                      style: pjs(15, w: FontWeight.w600),
                      decoration: InputDecoration(
                        hintText: 'Cari di postingan tersimpan',
                        hintStyle: pjs(15, color: PC.muted),
                        isDense: true,
                        filled: true,
                        fillColor: const Color(0xFFF1F5F9),
                        prefixIcon: const WIcon(Icons.search_rounded, size: 20),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(100),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                SizedBox(
                  height: 46,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _FilterChip(
                        label: 'Semua (${_countOf(null)})',
                        icon: Icons.auto_awesome_rounded,
                        selected: _tag == null,
                        onTap: () => setState(() => _tag = null),
                      ),
                      for (final t in _tagChoices)
                        _FilterChip(
                          label: '$t (${_countOf(t)})',
                          icon: t.toLowerCase().contains('kisi')
                              ? Icons.menu_book_outlined
                              : Icons.chat_bubble_outline_rounded,
                          selected: _tag == t,
                          onTap: () => setState(() => _tag = t),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: _content()),
        ],
      ),
    );
  }

  Widget _content() {
    if (_error != null && _items.isEmpty) {
      return ProfileNotice(
        icon: Icons.cloud_off_rounded,
        title: 'Gagal memuat',
        message: _error!,
        actionLabel: 'Coba lagi',
        onAction: () => _fetch(reset: true),
      );
    }
    if (_loading && _items.isEmpty) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2.4));
    }
    if (_items.isEmpty) {
      return ProfileNotice(
        icon: Icons.bookmark_border_rounded,
        mascot: EmptyMascots.noSaved,
        title: 'Belum Ada\nPostingan yang Disimpan',
        message: 'Saatnya simpan postingan menarik dan lihat kembali nanti!',
        actionLabel: 'Jelajahi postingan',
        onAction: () => context.go('/home'),
      );
    }
    var visible = _visible;
    if (!_newestFirst) visible = visible.reversed.toList();
    return Container(
      color: Colors.white,
      child: ListView(
        controller: _scroll,
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${visible.length} postingan',
                    style: pjs(14, color: PC.muted),
                  ),
                ),
                GestureDetector(
                  onTap: () => setState(() => _newestFirst = !_newestFirst),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const WIcon(Icons.sort_rounded, size: 18, color: PC.ink),
                      const SizedBox(width: 6),
                      Text(
                        _newestFirst ? 'Terbaru disimpan' : 'Terlama disimpan',
                        style: pjs(14, w: FontWeight.w600, color: PC.ink),
                      ),
                      const SizedBox(width: 4),
                      WIcon(
                        _newestFirst
                            ? Icons.arrow_downward_rounded
                            : Icons.arrow_upward_rounded,
                        size: 16,
                        color: PC.ink,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (visible.isEmpty)
            const ProfileNotice(
              icon: Icons.search_off_rounded,
              mascot: EmptyMascots.search,
              title: 'Pencarian Tidak Ditemukan',
              message:
                  'Coba gunakan kata kunci lain atau hapus filter yang sedang aktif.',
            ),
          for (final p in visible)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: _SavedCard(
                post: p,
                savedLabel: _savedLabel(p),
                onTap: () => _open(p),
                onUnsave: () => _unsave(p),
              ),
            ),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
            )
          else if (_error != null)
            Center(
              child: TextButton(
                onPressed: _fetch,
                child: const Text('Gagal memuat lagi. Coba lagi'),
              ),
            ),
        ],
      ),
    );
  }
}

class _SavedCard extends StatelessWidget {
  const _SavedCard({
    required this.post,
    required this.savedLabel,
    required this.onTap,
    required this.onUnsave,
  });

  final Post post;
  final String savedLabel;
  final VoidCallback onTap;
  final VoidCallback onUnsave;

  @override
  Widget build(BuildContext context) {
    final tag = post.tags.isEmpty ? null : post.tags.first.name;
    final anon = post.isAnonymous;
    final author = anon ? 'Anonim' : (post.authorUsername ?? 'Pengguna');
    final headline = postHeadline(post);
    final excerpt = post.parts.title == null
        ? ''
        : post.parts.body.replaceAll('\n', ' ').trim();
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: const BorderSide(color: Color(0xFFD9E0EE)),
      ),
      child: InkWell(
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (tag != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF2FF),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        tag,
                        style: pjs(
                          13.5,
                          w: FontWeight.w600,
                          color: PC.primary,
                        ),
                      ),
                    ),
                  const Spacer(),
                  GestureDetector(
                    onTap: onUnsave,
                    behavior: HitTestBehavior.opaque,
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: WIcon(
                        Icons.bookmark_rounded,
                        size: 26,
                        color: PC.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE0E7FF),
                      shape: BoxShape.circle,
                    ),
                    child: anon
                        ? const WIcon(
                            Icons.shield_outlined,
                            size: 18,
                            color: PC.muted,
                          )
                        : Text(
                            author.substring(0, 1).toUpperCase(),
                            style: pjs(
                              14,
                              w: FontWeight.w800,
                              color: PC.primary,
                            ),
                          ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      author,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: pjs(15, w: FontWeight.w700),
                    ),
                  ),
                  Text(
                    ' · ${Fmt.ago(post.createdAt)}',
                    style: pjs(13.5, color: PC.muted),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                headline,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: pjs(18, w: FontWeight.w800, height: 1.3),
              ),
              if (excerpt.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  excerpt,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: pjs(14.5, color: PC.muted, height: 1.4),
                ),
              ],
              const SizedBox(height: 12),
              const Divider(height: 1, color: Color(0xFFE5E9F2)),
              const SizedBox(height: 10),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const WIcon(
                          Icons.arrow_upward_rounded,
                          size: 16,
                          color: PC.ink,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '${post.score}',
                          style: pjs(14, w: FontWeight.w700),
                        ),
                        const SizedBox(width: 2),
                        const WIcon(
                          Icons.arrow_downward_rounded,
                          size: 16,
                          color: PC.ink,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  const WIcon(
                    Icons.chat_bubble_outline_rounded,
                    size: 18,
                    color: PC.muted,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '${post.commentCount} komentar',
                    style: pjs(13.5, color: PC.muted),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      savedLabel,
                      style: pjs(12.5, w: FontWeight.w600, color: PC.muted),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: Material(
          color: selected ? PC.primary : const Color(0xFFEEF2FF),
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  WIcon(
                    icon,
                    size: 18,
                    color: selected ? Colors.white : PC.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: pjs(
                      15,
                      w: FontWeight.w700,
                      color: selected ? Colors.white : PC.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
