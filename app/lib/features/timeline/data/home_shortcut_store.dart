import 'package:shared_preferences/shared_preferences.dart';

/// Menyimpan pilihan kategori pintasan di baris atas Home (di perangkat).
class HomeShortcutStore {
  const HomeShortcutStore();

  static const String _key = 'wts.home_shortcuts';

  /// Null = belum pernah diatur (pakai bawaan).
  Future<List<String>?> load() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_key);
  }

  Future<void> save(List<String> slugs) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, slugs);
  }
}
