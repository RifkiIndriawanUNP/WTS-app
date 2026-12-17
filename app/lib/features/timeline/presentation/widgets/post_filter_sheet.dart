import 'package:flutter/material.dart';

import '../../../../core/theme/home_ui.dart';
import '../../domain/post.dart';
import '../../domain/post_filter.dart';

/// Pilihan lembar Filter: kategori (tag), urutan, dan filter tambahan.
/// Dipakai bersama oleh Home dan Pencarian.
class PostFilterSelection {
  const PostFilterSelection({
    this.tagId,
    this.sort = PostSort.newest,
    this.filter = const PostFilter(),
  });

  /// Null = semua kategori.
  final int? tagId;
  final PostSort sort;
  final PostFilter filter;

  /// Jumlah pengaturan aktif (angka pada tombol Filter).
  int get activeCount =>
      (tagId != null ? 1 : 0) +
      (sort != PostSort.newest ? 1 : 0) +
      filter.activeCount;

  bool get isActive => activeCount > 0;

  PostFilterSelection copyWith({
    int? tagId,
    bool clearTag = false,
    PostSort? sort,
    PostFilter? filter,
  }) {
    return PostFilterSelection(
      tagId: clearTag ? null : (tagId ?? this.tagId),
      sort: sort ?? this.sort,
      filter: filter ?? this.filter,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PostFilterSelection &&
      other.tagId == tagId &&
      other.sort == sort &&
      other.filter == filter;

  @override
  int get hashCode => Object.hash(tagId, sort, filter);
}

/// Lembar Filter lengkap. Mengembalikan pilihan baru ("Terapkan"), atau null
/// bila ditutup tanpa menerapkan. Kategori diambil dari [tags] (data yang ada).
Future<PostFilterSelection?> showPostFilterSheet(
  BuildContext context, {
  required List<PostTag> tags,
  required PostFilterSelection current,
}) {
  return showHomeSheet<PostFilterSelection>(
    context,
    builder: (ctx) => _FilterSheet(tags: tags, initial: current),
  );
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.tags, required this.initial});

  final List<PostTag> tags;
  final PostFilterSelection initial;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late PostFilterSelection _draft = widget.initial;

  Widget _title(String text) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 12),
    child: Text(text, style: HomeText.s(18, weight: FontWeight.w700)),
  );

  Widget _switchCard({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5FC),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: HomeText.s(15, weight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(subtitle, style: HomeText.s(13, color: HomeColors.muted)),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: Colors.white,
            activeTrackColor: HomeColors.blue,
            inactiveThumbColor: Colors.white,
            inactiveTrackColor: const Color(0xFFCBD5E1),
            trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final f = _draft.filter;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Filter', style: HomeText.s(20, weight: FontWeight.w700)),
                _title('Kategori'),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    HomeChoiceChip(
                      label: 'Semua',
                      selected: _draft.tagId == null,
                      onTap: () =>
                          setState(() => _draft = _draft.copyWith(clearTag: true)),
                    ),
                    for (final t in widget.tags)
                      HomeChoiceChip(
                        label: t.name,
                        selected: _draft.tagId == t.id,
                        onTap: () =>
                            setState(() => _draft = _draft.copyWith(tagId: t.id)),
                      ),
                  ],
                ),
                _title('Waktu'),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final r in PostTimeRange.values)
                      HomeChoiceChip(
                        label: r.label,
                        selected: f.range == r,
                        onTap: () => setState(
                          () => _draft = _draft.copyWith(
                            filter: f.copyWith(range: r),
                          ),
                        ),
                      ),
                  ],
                ),
                _title('Urutkan'),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final s in PostSort.values)
                      HomeChoiceChip(
                        label: s.label,
                        selected: _draft.sort == s,
                        onTap: () =>
                            setState(() => _draft = _draft.copyWith(sort: s)),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                _switchCard(
                  title: 'Hanya postingan berfoto',
                  subtitle: 'Sembunyikan postingan tanpa gambar',
                  value: f.onlyWithImages,
                  onChanged: (v) => setState(
                    () => _draft = _draft.copyWith(
                      filter: f.copyWith(onlyWithImages: v),
                    ),
                  ),
                ),
                _switchCard(
                  title: 'Sembunyikan yang sudah selesai',
                  subtitle: 'Postingan yang ditandai "Selesai" oleh penulisnya',
                  value: f.hideClosed,
                  onChanged: (v) => setState(
                    () => _draft = _draft.copyWith(
                      filter: f.copyWith(hideClosed: v),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 18, 12, 16),
          child: Row(
            children: [
              Expanded(
                child: HomeOutlineButton(
                  label: 'Atur Ulang',
                  onTap: _draft.isActive
                      ? () => setState(() => _draft = const PostFilterSelection())
                      : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: HomeGradientButton(
                  label: 'Terapkan',
                  onTap: () => Navigator.of(context).pop(_draft),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
