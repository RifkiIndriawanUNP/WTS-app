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
  final target = userByUsername(name);
  if (target == null) {
    return;
  }
  final container = ProviderScope.containerOf(context);
  final me = container.read(currentUserProvider);
  if (target.id == me.id) {
    context.go('/chat');
    return;
  }
  try {
    final id = await container.read(dmRepositoryProvider).startDm(target.id);
    if (context.mounted) {
      context.push('/chat/dm/$id');
    }
  } on Failure catch (e) {
    if (context.mounted) {
      showSnack(context, e.message);
    }
  }
}
