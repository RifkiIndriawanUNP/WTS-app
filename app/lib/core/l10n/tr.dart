import 'package:flutter/material.dart';

import 'en_auth.dart';
import 'en_chat.dart';
import 'en_extra.dart';
import 'en_core.dart';
import 'en_home.dart';
import 'en_market.dart';
import 'en_profile.dart';

/// Kamus Indonesia -> Inggris (kunci = teks Indonesia persis).
final Map<String, String> _en = {
  ...kEnCore,
  ...kEnAuth,
  ...kEnExtra,
  ...kEnHome,
  ...kEnMarket,
  ...kEnChat,
  ...kEnProfile,
};

/// Terjemahkan [id] (teks Indonesia) bila bahasa aplikasi Inggris; selain itu
/// atau bila belum ada terjemahannya, teks asli dikembalikan.
///
/// Memakai [Localizations] sehingga widget ikut dibangun ulang saat bahasa
/// diganti di Pengaturan.
String tr(BuildContext context, String id) {
  final lang = Localizations.maybeLocaleOf(context)?.languageCode;
  if (lang != 'en') return id;
  return _en[id] ?? _en[id.trim()] ?? id;
}
