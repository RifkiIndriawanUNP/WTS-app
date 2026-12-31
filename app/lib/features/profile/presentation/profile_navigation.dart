import 'package:wts/shared/widgets/page_tag.dart';
import 'package:flutter/material.dart';

import 'screens/profile_screen.dart';

/// Buka profil seorang pengguna lewat Navigator. A dapat menggantinya dengan
/// `context.push(ProfileRoutes.userPath(username))`.
void openUserProfile(BuildContext context, String username) {
  final tag = 'user:${username.replaceFirst('@', '')}';
  if (PageTag.backTo(context, tag)) return;
  Navigator.of(context, rootNavigator: true).push<void>(
    MaterialPageRoute(
      builder: (_) => PageTag(
        tag: tag,
        child: ProfileScreen(username: username, showBack: true),
      ),
    ),
  );
}
