/// Semua data contoh (akun, postingan, komentar, barang Market, chat, notifikasi, moderasi). Barrel.
///
/// Aturan: data contoh hanya dibaca oleh repo palsu (`Fake*Repository`).
/// UI dan domain TIDAK boleh mengimpor folder ini.
library;

export 'dummy_accounts.dart';
export 'dummy_chats.dart';
export 'dummy_comments.dart';
export 'dummy_directory.dart';
export 'dummy_market.dart';
export 'dummy_notifications.dart';
export 'dummy_posts.dart';
export 'dummy_reports.dart';
