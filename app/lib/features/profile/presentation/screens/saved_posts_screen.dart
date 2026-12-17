import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../timeline/data/post_repository.dart';
import '../../../timeline/domain/post.dart';
import '../../../timeline/presentation/providers/feed_providers.dart';
import '../../../timeline/presentation/screens/post_detail_screen.dart';
import '../widgets/profile_content.dart';
import '../../../../shared/widgets/app_ui.dart';
import '../../../../shared/widgets/app_icons.dart';

/// Postingan yang disimpan. Dibuka dari kartu "Tersimpan" di profil (satu-satunya
/// pintu; sebelumnya tab Saved). Logika muat/simpan sama dengan tab Saved lama.
class SavedPostsScreen extends ConsumerStatefulWidget {
  const SavedPostsScreen({super.key});

  @override
  ConsumerState<SavedPostsScreen> createState() => _SavedPostsScreenState();
}

class _SavedPostsScreenState extends ConsumerState<SavedPostsScreen> {
  static const Color _headerBg = Color(0xFFDFE8F9);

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
      ..showSnackBar(SnackBar(content: Text(message)));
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
            padding: const EdgeInsets.fromLTRB(16, 4, 0, 14),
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
                        fillColor: Colors.white,
                        prefixIcon: const WIcon(Icons.search_rounded, size: 20),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(100),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                SizedBox(
                  height: 42,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _FilterChip(
                        label: 'Semua',
                        selected: _tag == null,
                        onTap: () => setState(() => _tag = null),
                      ),
                      for (final t in _tagChoices)
                        _FilterChip(
                          label: t,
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
      return const ProfileNotice(
        icon: Icons.bookmark_border_rounded,
        title: 'Belum ada yang disimpan',
        message: 'Ketuk ikon simpan pada postingan untuk menyimpannya di sini.',
      );
    }
    final visible = _visible;
    return Container(
      color: Colors.white,
      child: ListView(
        controller: _scroll,
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: InfoBanner(
              child: Text.rich(
                TextSpan(
                  style: pjs(13, color: PC.bannerText, height: 1.4),
                  children: [
                    const TextSpan(
                      text: 'Hanya postingan. Barang yang kamu love ada di ',
                    ),
                    TextSpan(
                      text: 'Market › Favorit',
                      style: pjs(
                        13,
                        w: FontWeight.w800,
                        color: PC.bannerText,
                        height: 1.4,
                      ),
                    ),
                    const TextSpan(text: '.'),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${visible.length} postingan',
                    style: pjs(13.5, color: PC.muted),
                  ),
                ),
                Text('Terbaru disimpan', style: pjs(13.5, color: PC.muted)),
              ],
            ),
          ),
          if (visible.isEmpty)
            const ProfileNotice(
              icon: Icons.search_off_rounded,
              title: 'Tidak ada hasil',
              message: 'Coba kata kunci atau kategori lain.',
            ),
          for (final p in visible)
            ProfilePostRow(
              post: p,
              showAuthor: true,
              onTap: () => _open(p),
              onUnsave: () => _unsave(p),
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

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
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
          color: selected ? PC.ink : Colors.white,
          shape: StadiumBorder(
            side: BorderSide(color: selected ? PC.ink : const Color(0xFFCBD5E1)),
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Center(
                child: Text(
                  label,
                  style: pjs(
                    14.5,
                    w: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? Colors.white : PC.ink,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
