import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wts/core/l10n/tr_text.dart';
import 'package:wts/core/theme/dark_palette.dart';
import 'package:wts/core/theme/home_ui.dart';
import 'package:wts/features/profile/domain/public_profile.dart';
import 'package:wts/features/profile/presentation/providers/profile_providers.dart';
import 'package:wts/shared/widgets/avatar_style.dart';
import 'package:wts/shared/widgets/common_widgets.dart';
import 'package:wts/shared/widgets/skeletons.dart';
import 'package:wts/shared/widgets/user_avatar.dart';

/// Panjang kata kunci minimum (sama dengan pencarian postingan).
const int _minChars = 2;

/// Hasil pencarian orang per kata kunci.
final peopleSearchProvider = FutureProvider.autoDispose
    .family<List<PublicProfile>, String>((ref, query) async {
      final text = query.trim().replaceFirst('@', '');
      if (text.length < _minChars) return const [];
      return ref.read(profileRepositoryProvider).searchUsers(text);
    }, retry: (_, _) => null);

/// Daftar orang untuk pencarian global.
///
/// [limit] diisi untuk tampilan ringkas di tab Semua (tanpa scroll sendiri);
/// kosong untuk tab Orang.
class PeopleSearchResults extends ConsumerWidget {
  const PeopleSearchResults({super.key, required this.query, this.limit});

  final String query;
  final int? limit;

  Widget _note(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
    child: Text(
      text,
      style: HomeText.s(13.5, color: HomeColors.muted.textTone),
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final compact = limit != null;
    if (query.trim().replaceFirst('@', '').length < _minChars) {
      return _note('Ketik minimal $_minChars huruf username.');
    }

    return ref
        .watch(peopleSearchProvider(query))
        .when(
          loading: () => Skeleton.list(count: compact ? 2 : 5),
          error: (_, _) => Center(
            child: TextButton(
              onPressed: () => ref.invalidate(peopleSearchProvider(query)),
              child: const Text('Gagal mencari orang. Coba lagi'),
            ),
          ),
          data: (list) {
            if (list.isEmpty) {
              if (compact) {
                return _note('Tidak ada orang untuk “${query.trim()}”.');
              }
              return const EmptyState(
                mascot: EmptyMascots.search,
                title: 'Orang tidak ditemukan',
                message: 'Coba periksa ejaan username-nya.',
              );
            }
            if (compact) {
              return Column(
                children: [
                  for (final p in list.take(limit!)) _PersonTile(profile: p),
                ],
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.only(top: 8, bottom: 32),
              keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
              itemCount: list.length,
              itemBuilder: (_, i) => _PersonTile(profile: list[i]),
            );
          },
        );
  }
}

class _PersonTile extends StatelessWidget {
  const _PersonTile({required this.profile});

  final PublicProfile profile;

  @override
  Widget build(BuildContext context) {
    final name = profile.username;
    final detail = [
      ?profile.prodiName,
      if (profile.angkatan != null) '${profile.angkatan}',
    ].join(' · ');

    return InkWell(
      onTap: () => openAuthorProfile(context, name),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            UserAvatar(
              initials: name.isEmpty ? '?' : name[0].toUpperCase(),
              imagePath: profile.avatarPath,
              size: 46,
              glass: false,
              color: AvatarStyle.colorFor(name),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          '@$name',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: HomeText.s(15, weight: FontWeight.w700),
                        ),
                      ),
                      if (profile.isOfficial) ...[
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.verified_rounded,
                          size: 16,
                          color: HomeColors.blue,
                        ),
                      ],
                    ],
                  ),
                  if (detail.isNotEmpty)
                    Text(
                      detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: HomeText.s(
                        13,
                        color: HomeColors.muted.textTone,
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
