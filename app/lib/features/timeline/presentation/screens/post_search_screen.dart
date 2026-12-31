import 'package:wts/core/theme/dark_palette.dart';
import 'package:wts/features/timeline/presentation/widgets/post_tag_chip.dart';
import 'package:wts/features/timeline/presentation/widgets/synced_vote.dart';
import 'package:wts/shared/widgets/motion.dart';
import 'package:wts/shared/widgets/wts_back_button.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/home_ui.dart';
import '../../../../core/utils/format.dart';
import '../../data/post_repository.dart';
import '../../data/search_history_store.dart';
import '../../domain/post.dart';
import '../providers/feed_providers.dart';
import '../widgets/post_filter_sheet.dart';
import '../widgets/post_navigation.dart';
import 'post_detail_screen.dart';
import '../../domain/post_filter.dart';
import '../../../../shared/widgets/app_icons.dart';
import '../../../market/presentation/market_search_results.dart';
import '../../../profile/presentation/widgets/people_search_results.dart';

import 'package:wts/core/l10n/tr_text.dart';
import 'package:wts/shared/widgets/common_widgets.dart'
    show EmptyMascots, EmptyState;

import '../../../market/presentation/market_providers.dart';

enum _Mode { suggestions, results }

enum _Status { idle, tooShort, loading, ready, error }

/// Urutan tab sesuai desain.
const List<String> _tabs = ['Semua', 'Orang', 'Postingan', 'Market'];

/// Kata kunci pada "Pencarian populer" (desain #23).
const List<String> _popularSearches = [
  'Kisi-kisi UTS',
  'Jual beli',
  'Info beasiswa',
  'Info magang',
  'Kos dekat kampus',
];

/// Pencarian: riwayat & saran saat mengetik, lalu hasil bertab (Semua /
/// Orang / Postingan / Market) dengan filter lengkap. Riwayat tersimpan di
/// perangkat.
///
/// Tab **Orang** mencari lewat username; **Market** memakai data tab Market.
/// Keduanya bisa diganti lewat [peopleTabBuilder] / [marketTabBuilder].
class PostSearchScreen extends ConsumerStatefulWidget {
  const PostSearchScreen({
    super.key,
    this.initialQuery,
    this.initialTagId,
    this.history = const SearchHistoryStore(),
    this.peopleTabBuilder,
    this.marketTabBuilder,
  });

  final String? initialQuery;

  /// Langsung tampilkan postingan berkategori ini (kolom cari kosong).
  final int? initialTagId;
  final SearchHistoryStore history;
  final Widget Function(BuildContext context, String query)? peopleTabBuilder;
  final Widget Function(BuildContext context, String query)? marketTabBuilder;

  @override
  ConsumerState<PostSearchScreen> createState() => _PostSearchScreenState();
}

class _PostSearchScreenState extends ConsumerState<PostSearchScreen> {
  static const int _pageSize = 10;
  static const int _minChars = 2;

  final TextEditingController _input = TextEditingController();
  final FocusNode _focus = FocusNode();
  final ScrollController _scroll = ScrollController();

  _Mode _mode = _Mode.suggestions;
  _Status _status = _Status.idle;
  int _tab = 0;
  String _query = '';
  PostFilterSelection _sel = const PostFilterSelection();
  List<Post> _items = [];
  bool _hasMore = false;
  bool _loadingMore = false;
  bool _loadMoreFailed = false;
  String? _error;
  int _generation = 0;
  List<String> _history = const [];

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _focus.addListener(() {
      if (_focus.hasFocus && _mode == _Mode.results && mounted) {
        setState(() => _mode = _Mode.suggestions);
      }
    });
    widget.history.load().then((h) {
      if (mounted) {
        setState(() => _history = h);
      }
    });
    final initial = widget.initialQuery;
    if (widget.initialTagId != null) {
      _sel = PostFilterSelection(tagId: widget.initialTagId);
      _mode = _Mode.results;
      _tab = 2;
      WidgetsBinding.instance.addPostFrameCallback((_) => _run());
    } else if (initial != null && initial.trim().isNotEmpty) {
      _input.text = initial;
      WidgetsBinding.instance.addPostFrameCallback((_) => _submit(initial));
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _focus.requestFocus();
        }
      });
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_tab == 2 &&
        _scroll.hasClients &&
        _scroll.position.pixels > _scroll.position.maxScrollExtent - 400) {
      _loadMore();
    }
  }

  // ---- Data ---------------------------------------------------------------

  /// Boleh mencari: kata kunci cukup panjang, atau ada kategori/filter aktif.
  bool get _canRun => _query.length >= _minChars || _sel.isActive;

  void _submit(String raw) {
    final q = raw.trim();
    _focus.unfocus();
    _input.text = q;
    setState(() {
      _query = q;
      _mode = _Mode.results;
      _tab = 0;
    });
    if (!_canRun) {
      setState(() => _status = _Status.tooShort);
      return;
    }
    if (q.length >= _minChars) {
      widget.history.add(q).then((h) {
        if (mounted) {
          setState(() => _history = h);
        }
      });
    }
    _run();
  }

  Future<void> _run() async {
    final gen = ++_generation;
    setState(() {
      _status = _Status.loading;
      _error = null;
      _loadMoreFailed = false;
    });
    try {
      final page = await ref
          .read(postRepositoryProvider)
          .fetchFeed(
            sort: _sel.sort,
            tagId: _sel.tagId,
            query: _query.isEmpty ? null : _query,
            filter: _sel.filter,
            limit: _pageSize,
          );
      if (!mounted || gen != _generation) {
        return;
      }
      setState(() {
        _items = page.items;
        _hasMore = page.hasMore;
        _status = _Status.ready;
      });
    } on PostException catch (e) {
      if (mounted && gen == _generation) {
        setState(() {
          _status = _Status.error;
          _error = e.message;
        });
      }
    }
  }

  Future<void> _loadMore() async {
    if (_status != _Status.ready || !_hasMore || _loadingMore) {
      return;
    }
    final gen = _generation;
    setState(() {
      _loadingMore = true;
      _loadMoreFailed = false;
    });
    try {
      final page = await ref
          .read(postRepositoryProvider)
          .fetchFeed(
            sort: _sel.sort,
            tagId: _sel.tagId,
            query: _query.isEmpty ? null : _query,
            filter: _sel.filter,
            offset: _items.length,
            limit: _pageSize,
          );
      if (!mounted || gen != _generation) {
        return;
      }
      setState(() {
        _items = [..._items, ...page.items];
        _hasMore = page.hasMore;
        _loadingMore = false;
      });
    } on PostException {
      if (mounted && gen == _generation) {
        setState(() {
          _loadingMore = false;
          _loadMoreFailed = true;
        });
      }
    }
  }

  Future<void> _openFilter() async {
    final tags =
        ref.read(timelineTagsProvider).asData?.value ?? const <PostTag>[];
    final result = await showPostFilterSheet(
      context,
      tags: tags,
      current: _sel,
    );
    if (result != null && mounted && result != _sel) {
      setState(() {
        _sel = result;
        if (_tab != 2) {
          _tab = 2;
        }
      });
      if (_canRun) {
        // Dari layar riwayat pun, menerapkan filter langsung menampilkan hasil.
        _focus.unfocus();
        setState(() => _mode = _Mode.results);
        _run();
      } else {
        setState(() => _mode = _Mode.suggestions);
      }
    }
  }

  void _setSel(PostFilterSelection next) {
    setState(() => _sel = next);
    if (_canRun) {
      _run();
    } else {
      // Tidak ada kata kunci maupun filter: kembali ke riwayat & kategori.
      setState(() {
        _mode = _Mode.suggestions;
        _items = [];
      });
    }
  }

  void _openPost(Post post) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => PostDetailScreen(postId: post.id, initial: post),
      ),
    );
  }

  // ---- Tampilan -----------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final inResults = _mode == _Mode.results;
    return Scaffold(
      backgroundColor: Color(0xFFEEF2FF).surfaceTone,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  const WtsBackButton(),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Morph(
                      tag: 'home-search',
                      icon: Icons.search,
                      child: _field(),
                    ),
                  ),
                  // Desain #23: tombol filter juga ada di layar riwayat.
                  const SizedBox(width: 10),
                  Morph(
                    tag: 'home-filter',
                    icon: Icons.filter_alt_outlined,
                    child: _FilterButton(
                      count: _sel.activeCount,
                      onTap: _openFilter,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white.surfaceTone,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
                ),
                clipBehavior: Clip.antiAlias,
                child: inResults ? _results() : _suggestions(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field() {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white.surfaceTone,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        children: [
          WIcon(
            Icons.search_rounded,
            size: 26,
            color: Color(0xFF334155).textTone,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _input,
              focusNode: _focus,
              textInputAction: TextInputAction.search,
              style: HomeText.s(16),
              cursorColor: HomeColors.blue,
              decoration: InputDecoration(
                hintText: 'Cari postingan, orang, atau barang',
                hintStyle: HomeText.s(15, color: HomeColors.faint.textTone),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: (_) => setState(() {}),
              onSubmitted: _submit,
            ),
          ),
          if (_input.text.isNotEmpty)
            InkResponse(
              onTap: () {
                _input.clear();
                setState(() => _mode = _Mode.suggestions);
                _focus.requestFocus();
              },
              child: Padding(
                padding: EdgeInsets.all(4),
                child: WIcon(
                  Icons.cancel_outlined,
                  size: 26,
                  color: Color(0xFF334155).textTone,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // -- Riwayat & saran --

  List<String> _suggestionList() {
    final q = _input.text.trim();
    if (q.isEmpty) {
      return _history;
    }
    final lower = q.toLowerCase();
    final tagNames =
        (ref.read(timelineTagsProvider).asData?.value ?? const <PostTag>[]).map(
          (t) => t.name,
        );
    final out = <String>[q];
    for (final s in [..._history, ...tagNames]) {
      if (s.toLowerCase().contains(lower) &&
          !out.any((o) => o.toLowerCase() == s.toLowerCase())) {
        out.add(s);
      }
      if (out.length >= 6) {
        break;
      }
    }
    return out;
  }

  Widget _suggestions() {
    final list = _suggestionList();
    final empty = _input.text.trim().isEmpty;

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 24),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        if (empty && list.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Pencarian terakhir',
                    style: HomeText.s(15, weight: FontWeight.w700),
                  ),
                ),
                InkWell(
                  onTap: () async {
                    await widget.history.clear();
                    if (mounted) {
                      setState(() => _history = const []);
                    }
                  },
                  child: Text(
                    'Hapus semua',
                    style: HomeText.s(
                      13,
                      weight: FontWeight.w600,
                      color: HomeColors.blue.textTone,
                    ),
                  ),
                ),
              ],
            ),
          ),
        for (final s in list)
          _SuggestionRow(
            text: s,
            query: _input.text.trim(),
            isHistory: empty,
            onTap: () => _submit(s),
            onFill: () {
              _input.text = s;
              _input.selection = TextSelection.collapsed(offset: s.length);
              setState(() {});
            },
            onRemove: empty
                ? () async {
                    final next = await widget.history.remove(s);
                    if (mounted) {
                      setState(() => _history = next);
                    }
                  }
                : null,
          ),
        if (empty) ...[
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
            child: Text(
              'Pencarian populer',
              style: HomeText.s(15, weight: FontWeight.w700),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final k in _popularSearches)
                  _PopularChip(label: k, onTap: () => _submit(k)),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // -- Hasil --

  Widget _results() {
    return Column(
      children: [
        _TabBar(index: _tab, onChanged: (i) => setState(() => _tab = i)),
        Divider(height: 1, color: Color(0xFFE9EDF6).lineTone),
        Expanded(child: _tabBody()),
      ],
    );
  }

  Widget _peopleTab() =>
      widget.peopleTabBuilder?.call(context, _query) ??
      PeopleSearchResults(query: _query);

  Widget _marketTab() =>
      widget.marketTabBuilder?.call(context, _query) ??
      MarketSearchResults(query: _query);

  Widget _tabBody() {
    // Orang & Market tidak bergantung pada hasil postingan.
    if (_tab == 1) {
      return _peopleTab();
    }
    if (_tab == 3) {
      return _marketTab();
    }

    switch (_status) {
      case _Status.idle:
        return const SizedBox.shrink();
      case _Status.tooShort:
        return const _Notice(
          icon: Icons.keyboard_rounded,
          title: 'Ketik minimal $_minChars huruf',
        );
      case _Status.loading:
        return const _ResultSkeleton();
      case _Status.error:
        return _Notice(
          icon: Icons.cloud_off_rounded,
          mascot: EmptyMascots.offline,
          title: 'Pencarian gagal',
          message: _error,
          actionLabel: 'Coba lagi',
          onAction: _run,
        );
      case _Status.ready:
        break;
    }
    return _tab == 2 ? _postsList() : _allList();
  }

  Widget _sectionNote(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
    child: Text(
      text,
      style: HomeText.s(13.5, color: HomeColors.muted.textTone),
    ),
  );

  Widget _allList() {
    // Tidak ada postingan DAN tidak ada barang: satu layar kosong bermaskot
    // (desain #112), bukan dua catatan teks.
    final marketItems = ref.watch(marketSearchProvider(_query)).asData?.value;
    final people = ref.watch(peopleSearchProvider(_query)).asData?.value;
    if (_items.isEmpty && marketItems != null && people != null) {
      if (marketItems.isEmpty && people.isEmpty) {
        return EmptyState(
          mascot: EmptyMascots.search,
          title: 'Pencarian Tidak Ditemukan',
          message: 'Coba gunakan kata kunci lain atau hapus filter yang sedang aktif.',
          actionLabel: _sel.activeCount > 0 ? 'Hapus filter' : null,
          outlined: true,
          onAction: _sel.activeCount > 0
              ? () => _setSel(const PostFilterSelection())
              : null,
        );
      }
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        _SectionHeader(
          title: 'Orang',
          onSeeAll: () => setState(() => _tab = 1),
        ),
        PeopleSearchResults(query: _query, limit: 3),
        _SectionHeader(
          title: 'Postingan',
          onSeeAll: _items.isEmpty ? null : () => setState(() => _tab = 2),
        ),
        if (_items.isEmpty)
          _sectionNote('Tidak ada postingan untuk “$_query”.')
        else
          for (final p in _items.take(3))
            _PostTile(
              post: p,
              query: _query,
              onTap: () => _openPost(p),
              onTagTap: (t) => openTagSearch(context, t),
            ),
        _SectionHeader(
          title: 'Market',
          onSeeAll: () => setState(() => _tab = 3),
        ),
        MarketSearchResults(query: _query, limit: 4),
      ],
    );
  }

  Widget _postsList() {
    final chips = _activeChips();
    return ListView(
      controller: _scroll,
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        if (chips.isNotEmpty)
          SizedBox(
            height: 62,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              children: [
                for (final c in chips) ...[c, const SizedBox(width: 10)],
                Center(
                  child: InkWell(
                    onTap: () => _setSel(const PostFilterSelection()),
                    child: Text(
                      'Hapus semua',
                      style: HomeText.s(
                        14,
                        weight: FontWeight.w600,
                        color: HomeColors.blue.textTone,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Text(
            '${_items.length}${_hasMore ? '+' : ''} postingan',
            style: HomeText.s(14, color: HomeColors.muted.textTone),
          ),
        ),
        if (_items.isEmpty)
          _Notice(
            icon: Icons.search_off_rounded,
            mascot: EmptyMascots.search,
            title: _query.isEmpty
                ? 'Belum ada postingan'
                : 'Pencarian Tidak Ditemukan',
            message: 'Coba gunakan kata kunci lain atau hapus filter yang sedang aktif.',
            shrink: true,
          )
        else
          for (var i = 0; i < _items.length; i++) ...[
            _PostTile(
              post: _items[i],
              query: _query,
              detailed: true,
              onTap: () => _openPost(_items[i]),
              onTagTap: (t) => openTagSearch(context, t),
            ),
            if (i < _items.length - 1)
              Divider(height: 1, color: Color(0xFFE9EDF6).lineTone),
          ],
        if (_loadingMore)
          const Padding(
            padding: EdgeInsets.all(20),
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.4),
              ),
            ),
          )
        else if (_loadMoreFailed)
          TextButton(
            onPressed: _loadMore,
            child: const Text('Gagal memuat. Coba lagi'),
          ),
      ],
    );
  }

  List<Widget> _activeChips() {
    final tags =
        ref.read(timelineTagsProvider).asData?.value ?? const <PostTag>[];
    final out = <Widget>[];
    if (_sel.tagId != null) {
      final name = tags.where((t) => t.id == _sel.tagId).map((t) => t.name);
      out.add(
        _FilterChipX(
          label: name.isEmpty ? 'Kategori' : name.first,
          onRemove: () => _setSel(_sel.copyWith(clearTag: true)),
        ),
      );
    }
    if (_sel.sort != PostSort.newest) {
      out.add(
        _FilterChipX(
          label: _sel.sort.label,
          onRemove: () => _setSel(_sel.copyWith(sort: PostSort.newest)),
        ),
      );
    }
    if (_sel.filter.range != PostTimeRange.all) {
      out.add(
        _FilterChipX(
          label: _sel.filter.range.label,
          onRemove: () => _setSel(
            _sel.copyWith(
              filter: _sel.filter.copyWith(range: PostTimeRange.all),
            ),
          ),
        ),
      );
    }
    if (_sel.filter.onlyWithImages) {
      out.add(
        _FilterChipX(
          label: 'Berfoto',
          onRemove: () => _setSel(
            _sel.copyWith(filter: _sel.filter.copyWith(onlyWithImages: false)),
          ),
        ),
      );
    }
    if (_sel.filter.hideClosed) {
      out.add(
        _FilterChipX(
          label: 'Tanpa yang selesai',
          onRemove: () => _setSel(
            _sel.copyWith(filter: _sel.filter.copyWith(hideClosed: false)),
          ),
        ),
      );
    }
    return out;
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.onSeeAll});

  final String title;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: HomeText.s(18, weight: FontWeight.w700)),
          ),
          if (onSeeAll != null)
            InkWell(
              onTap: onSeeAll,
              child: Text(
                'Lihat semua',
                style: HomeText.s(
                  14,
                  weight: FontWeight.w600,
                  color: HomeColors.blue.textTone,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Satu hasil postingan (ringkas). [detailed] = tab Postingan.
class _PostTile extends StatelessWidget {
  const _PostTile({
    required this.post,
    required this.query,
    required this.onTap,
    required this.onTagTap,
    this.detailed = false,
  });

  final Post post;
  final String query;
  final VoidCallback onTap;
  final ValueChanged<PostTag> onTagTap;
  final bool detailed;

  List<InlineSpan> _highlight(String text, TextStyle base) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      return [TextSpan(text: text)];
    }
    final lower = text.toLowerCase();
    final spans = <InlineSpan>[];
    var i = 0;
    while (i < text.length) {
      final at = lower.indexOf(q, i);
      if (at < 0) {
        spans.add(TextSpan(text: text.substring(i)));
        break;
      }
      if (at > i) {
        spans.add(TextSpan(text: text.substring(i, at)));
      }
      spans.add(
        TextSpan(
          text: text.substring(at, at + q.length),
          style: base.copyWith(color: HomeColors.blue.textTone),
        ),
      );
      i = at + q.length;
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final parts = post.parts;
    final title = parts.title ?? parts.body;
    final ago = Fmt.ago(post.createdAt, now: DateTime.now());
    final titleStyle = HomeText.s(14.5, weight: FontWeight.w700, height: 1.35);
    final meta = HomeText.s(11.5, color: HomeColors.muted.textTone);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (post.tags.isNotEmpty)
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final t in post.tags)
                    PostTagChip(
                      label: t.name,
                      accent: TagColors.of(t.id),
                      onTap: () => onTagTap(t),
                      compact: true,
                    ),
                ],
              ),
            if (post.tags.isNotEmpty) const SizedBox(height: 5),
            Text.rich(
              TextSpan(
                style: titleStyle,
                children: _highlight(title, titleStyle),
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            if (detailed)
              Row(
                children: [
                  Flexible(
                    child: Text(
                      '${post.authorLabel} · $ago',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: meta,
                    ),
                  ),
                  const SizedBox(width: 8),
                  SyncedVote(post, compact: true),
                  const SizedBox(width: 8),
                  WIcon(
                    Icons.chat_bubble_outline_rounded,
                    size: 14,
                    color: HomeColors.muted.textTone,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    Fmt.count(post.commentCount),
                    style: HomeText.s(
                      12,
                      weight: FontWeight.w600,
                      color: HomeColors.muted.textTone,
                    ),
                  ),
                ],
              )
            else
              Text(
                '${post.authorLabel} • $ago • ${post.commentCount} komentar',
                style: meta,
              ),
          ],
        ),
      ),
    );
  }
}

class _SuggestionRow extends StatelessWidget {
  const _SuggestionRow({
    required this.text,
    required this.query,
    required this.isHistory,
    required this.onTap,
    required this.onFill,
    this.onRemove,
  });

  final String text;
  final String query;
  final bool isHistory;
  final VoidCallback onTap;
  final VoidCallback onFill;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final base = HomeText.s(
      16,
      weight: isHistory ? FontWeight.w600 : FontWeight.w400,
    );
    final bold = HomeText.s(16, weight: FontWeight.w800);
    final q = query.toLowerCase();
    final matches = q.isNotEmpty && text.toLowerCase().startsWith(q);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFEEF1F8).surfaceTone,
              ),
              child: WIcon(
                isHistory ? Icons.history_rounded : Icons.search_rounded,
                size: 24,
                color: Color(0xFF5B6B8C).textTone,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text.rich(
                matches
                    ? TextSpan(
                        children: [
                          TextSpan(
                            text: text.substring(0, q.length),
                            style: bold,
                          ),
                          TextSpan(text: text.substring(q.length), style: base),
                        ],
                      )
                    : TextSpan(text: text, style: q.isEmpty ? base : bold),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (onRemove != null)
              IconButton(
                onPressed: onRemove,
                tooltip: 'Hapus dari riwayat',
                icon: WIcon(
                  Icons.close_rounded,
                  size: 20,
                  color: HomeColors.muted.textTone,
                ),
              ),
            if (!isHistory)
              IconButton(
                onPressed: onFill,
                tooltip: 'Isi kolom pencarian',
                icon: WIcon(
                  Icons.north_west_rounded,
                  size: 22,
                  color: HomeColors.blue.textTone,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  const _FilterButton({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        HomeCircleButton(
          icon: Icons.filter_alt_outlined,
          tooltip: 'Filter',
          onTap: onTap,
        ),
        if (count > 0)
          Positioned(
            right: -2,
            top: -4,
            child: IgnorePointer(
              child: Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: HomeColors.blue.surfaceTone,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$count',
                  style: HomeText.s(
                    12,
                    weight: FontWeight.w800,
                    color: Colors.white.textTone,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _TabBar extends StatelessWidget {
  const _TabBar({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: Row(
        children: [
          for (var i = 0; i < _tabs.length; i++)
            Expanded(
              child: InkWell(
                onTap: () => onChanged(i),
                child: Column(
                  children: [
                    Expanded(
                      child: Center(
                        child: Text(
                          _tabs[i],
                          style: HomeText.s(
                            16,
                            weight: i == index
                                ? FontWeight.w700
                                : FontWeight.w600,
                            color: i == index
                                ? HomeColors.ink.textTone
                                : HomeColors.muted.textTone,
                          ),
                        ),
                      ),
                    ),
                    Container(
                      height: 2.5,
                      margin: const EdgeInsets.symmetric(horizontal: 14),
                      color: (i == index ? HomeColors.blue : Colors.transparent)
                          .surfaceTone,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FilterChipX extends StatelessWidget {
  const _FilterChipX({required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 0, 8, 0),
      decoration: BoxDecoration(
        color: HomeColors.tint.surfaceTone,
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: Color(0xFFD5E2FB).lineTone),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: HomeText.s(14, weight: FontWeight.w600)),
          InkResponse(
            onTap: onRemove,
            child: Padding(
              padding: EdgeInsets.all(6),
              child: WIcon(
                Icons.close_rounded,
                size: 17,
                color: HomeColors.blue.textTone,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.mascot,
    this.shrink = false,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Path aset maskot; bila diisi, menggantikan ikon.
  final String? mascot;
  final bool shrink;

  @override
  Widget build(BuildContext context) {
    final col = Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (mascot != null)
            Image.asset(
              mascot!,
              width: EmptyMascots.width,
              fit: BoxFit.contain,
              errorBuilder: (_, error, _) {
                debugPrint('Maskot gagal dimuat: $mascot ($error)');
                return const SizedBox.shrink();
              },
            )
          else
            WIcon(icon, size: 48, color: HomeColors.faint.textTone),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: HomeText.s(16, weight: FontWeight.w700),
          ),
          if (message != null) ...[
            const SizedBox(height: 4),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: HomeText.s(13.5, color: HomeColors.muted.textTone),
            ),
          ],
          if (onAction != null) ...[
            const SizedBox(height: 14),
            TextButton(
              onPressed: onAction,
              child: Text(actionLabel ?? 'Coba lagi'),
            ),
          ],
        ],
      ),
    );
    return shrink ? col : Center(child: SingleChildScrollView(child: col));
  }
}

class _ResultSkeleton extends StatelessWidget {
  const _ResultSkeleton();

  @override
  Widget build(BuildContext context) {
    Widget bar(double? w, double h) => Container(
      width: w,
      height: h,
      decoration: BoxDecoration(
        color: HomeColors.chipBg.surfaceTone,
        borderRadius: BorderRadius.circular(8),
      ),
    );
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        for (var i = 0; i < 4; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                bar(90, 22),
                const SizedBox(height: 10),
                bar(double.infinity, 16),
                const SizedBox(height: 8),
                bar(200, 12),
              ],
            ),
          ),
      ],
    );
  }
}

/// Chip "Pencarian populer" (desain #23): latar biru muda, garis tipis.
class _PopularChip extends StatelessWidget {
  const _PopularChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: Color(0xFFE9EFFC).surfaceTone,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(color: Color(0xFFCBD7F0).lineTone),
        ),
        child: Text(
          label,
          style: HomeText.s(
            14,
            weight: FontWeight.w600,
            color: HomeColors.ink.textTone,
          ),
        ),
      ),
    );
  }
}
