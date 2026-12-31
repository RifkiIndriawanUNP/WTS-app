import 'package:wts/shared/widgets/page_tag.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:wts/core/session/session.dart';
import 'package:wts/core/supabase/failure.dart';
import 'package:wts/core/utils/guard.dart';
import 'package:wts/features/chat/presentation/dm_providers.dart';
import 'package:wts/shared/models/app_user.dart';

/// Mulai (atau buka lagi) DM dengan [username], lalu tampilkan ruangnya.
/// Dipakai tombol Chat di Profil dan tempat lain yang menyebut orang lain.
Future<void> openDirectMessage(BuildContext context, String username) async {
  final name = username.trim().replaceFirst('@', '');
  final container = ProviderScope.containerOf(context);
  final me = container.read(currentUserProvider);
  if (name == me.username) {
    context.go('/chat');
    return;
  }
  try {
    final repo = container.read(dmRepositoryProvider);
    // Orang yang belum pernah dimuat (mis. dari profil) dicari ke server.
    final targetId = userByUsername(name)?.id ?? await repo.findUserId(name);
    if (targetId == null) {
      if (context.mounted) showSnack(context, 'Pengguna tidak ditemukan.');
      return;
    }
    if (targetId == me.id) {
      if (context.mounted) context.go('/chat');
      return;
    }
    final id = await repo.startDm(targetId);
    if (context.mounted) {
      if (!PageTag.backTo(context, 'dm:$id')) context.push('/chat/dm/$id');
    }
  } on Failure catch (e) {
    if (context.mounted) {
      showSnack(context, e.message);
    }
  }
}
