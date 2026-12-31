import '../constants/app_constants.dart';

/// Semua fungsi mengembalikan pesan error (String) atau null jika valid.
/// Aturan harus sama dengan constraint database (lihat 0001_schema.sql).
abstract final class Validators {
  static final RegExp _emailRegex = RegExp(
    r'^[a-z0-9._%+\-]+@[a-z0-9.\-]+\.[a-z]{2,}$',
  );

  /// profiles.username: ^[a-z0-9_]{3,20}$
  static final RegExp _usernameRegex = RegExp(r'^[a-z0-9_]+$');

  static String normalizeEmail(String value) => value.trim().toLowerCase();

  static bool isCampusEmail(String value) => email(value) == null;

  static String? email(String? value) {
    final e = normalizeEmail(value ?? '');
    if (e.isEmpty) {
      return 'Masukkan email kampusmu';
    }
    if (!_emailRegex.hasMatch(e)) {
      return 'Format email belum benar';
    }
    if (!e.endsWith('@${AppConstants.campusEmailDomain}')) {
      return 'Gunakan email kampus @${AppConstants.campusEmailDomain}';
    }
    return null;
  }

  static String normalizeUsername(String value) => value.trim().toLowerCase();

  static String? username(String? value) {
    final u = normalizeUsername(value ?? '');
    if (u.isEmpty) {
      return 'Username wajib diisi';
    }
    if (u.length < AppConstants.usernameMin) {
      return 'Minimal ${AppConstants.usernameMin} karakter';
    }
    if (u.length > AppConstants.usernameMax) {
      return 'Maksimal ${AppConstants.usernameMax} karakter';
    }
    if (!_usernameRegex.hasMatch(u)) {
      return 'Hanya huruf kecil, angka, dan garis bawah (_)';
    }
    return null;
  }

  static String? bio(String? value) {
    final b = (value ?? '').trim();
    if (b.length > AppConstants.bioMax) {
      return 'Bio maksimal ${AppConstants.bioMax} karakter';
    }
    return null;
  }

  /// Samakan dengan config.toml: minimum_password_length = 8 dan
  /// password_requirements = "lower_upper_letters_digits".
  static final List<(String, bool Function(String))> passwordRules = [
    ('Minimal 8 karakter', (v) => v.length >= 8),
    ('Mengandung 1 angka', RegExp(r'[0-9]').hasMatch),
    ('Mengandung 1 huruf besar', RegExp(r'[A-Z]').hasMatch),
    ('Mengandung 1 huruf kecil', RegExp(r'[a-z]').hasMatch),
  ];

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) {
      return 'Masukkan kata sandi';
    }
    if (!passwordRules.every((r) => r.$2(v))) {
      return 'Kata sandi belum memenuhi syarat';
    }
    return null;
  }

  static bool isAllowedImagePath(String path) {
    final dot = path.lastIndexOf('.');
    if (dot < 0) {
      return false;
    }
    final ext = path.substring(dot + 1).toLowerCase();
    return AppConstants.allowedImageExtensions.contains(ext);
  }
}
