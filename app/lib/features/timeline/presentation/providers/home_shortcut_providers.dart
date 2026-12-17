import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/home_shortcut_store.dart';

/// Aturan kategori pintasan di baris atas Home. "Semua" selalu ada dan tidak
/// bisa dilepas. Kategori selain "Semua" minimal [minTags]; bersama "Semua"
/// dan tombol "+" baris itu selalu berisi minimal 5 item.
abstract final class HomeShortcutRules {
  static const List<String> defaultSlugs = ['wtb', 'kuesioner', 'informasi'];
  static const int minTags = 3;
}

/// Daftar slug tag yang menjadi pintasan (urut tampil).
class HomeShortcuts extends Notifier<List<String>> {
  final HomeShortcutStore _store = const HomeShortcutStore();

  @override
  List<String> build() {
    Future<void>.microtask(_load);
    return HomeShortcutRules.defaultSlugs;
  }

  Future<void> _load() async {
    final saved = await _store.load();
    if (saved != null && ref.mounted && saved.length >= HomeShortcutRules.minTags) {
      state = saved;
    }
  }

  /// Tambah/lepas [slug]. Mengembalikan false bila ditolak (sudah di batas
  /// minimal).
  bool toggle(String slug) {
    final has = state.contains(slug);
    if (has && state.length <= HomeShortcutRules.minTags) {
      return false;
    }
    state = has ? [for (final s in state) if (s != slug) s] : [...state, slug];
    _store.save(state);
    return true;
  }

  void reset() {
    state = HomeShortcutRules.defaultSlugs;
    _store.save(state);
  }
}

final homeShortcutsProvider = NotifierProvider<HomeShortcuts, List<String>>(
  HomeShortcuts.new,
);
