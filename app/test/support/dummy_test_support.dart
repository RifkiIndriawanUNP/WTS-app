import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wts/dummy/dummy.dart';
import 'package:wts/features/auth/domain/user_profile.dart';
import 'package:wts/shared/widgets/app_icons.dart';

/// Profil akun contoh [username] (id & peran sama dengan data contoh).
UserProfile dummyUser(String username) =>
    DummyDirectory.instance.byUsername(username)!.toUserProfile();

/// Pengguna masuk standar untuk tes. Postingan miliknya: p11, p15, p20.
UserProfile previewUser() => dummyUser('preview_user');

/// Cari ikon yang digambar lewat `WIcon(Icons.xxx)` (SVG bila ada padanan).
/// Pengganti `find.byIcon`.
Finder byWIcon(IconData icon) =>
    find.byWidgetPredicate((w) => w is WIcon && w.icon == icon);
