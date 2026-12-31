import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wts/features/chat/presentation/dm_providers.dart';

/// Siapa yang boleh memulai obrolan baru dengan pengguna.
enum ChatAudience {
  everyone(
    'Semua mahasiswa',
    'Mahasiswa terverifikasi mana pun bisa mengirim pesan.',
  ),
  nobody(
    'Tidak ada',
    'Tidak ada yang bisa memulai obrolan baru. Transaksi yang sedang berjalan tetap bisa dibalas.',
  );

  const ChatAudience(this.title, this.description);

  final String title;
  final String description;
}

/// Pilihan tema di Pengaturan: Terang, Gelap, atau mengikuti sistem (HP).
enum ThemePref {
  light('Terang'),
  dark('Gelap'),
  system('Sistem');

  const ThemePref(this.label);
  final String label;
}

/// Bahasa aplikasi di Pengaturan (ID / EN). Hanya preferensi lokal.
enum AppLanguage {
  id('ID'),
  en('EN');

  const AppLanguage(this.label);
  final String label;
}

/// Titik temu favorit untuk COD. Yang pertama dalam daftar = utama.
class MeetupPoint {
  const MeetupPoint({required this.name, required this.detail});

  final String name;
  final String detail;
}

class ProfileSettings {
  const ProfileSettings({
    this.notifChat = true,
    this.notifCod = true,
    this.notifPosts = true,
    this.anonymousByDefault = false,
    this.themePref = ThemePref.light,
    this.language = AppLanguage.id,
    this.chatAudience = ChatAudience.everyone,
    this.quickReplies = _defaultReplies,
    this.meetupPoints = _defaultPoints,
  });

  static const int maxQuickReplies = 10;
  static const int quickReplyMaxLength = 80;

  static const List<String> _defaultReplies = [
    'Barangnya masih ada?',
    'Bisa COD di kampus?',
    'Boleh nego ya?',
    'Oke, sampai ketemu ya',
    'Terima kasih!',
  ];

  static const List<MeetupPoint> _defaultPoints = [
    MeetupPoint(name: 'Perpustakaan kampus', detail: 'Gedung Perpustakaan, lantai 1'),
    MeetupPoint(name: 'Kantin', detail: 'Depan Kantin Pusat'),
    MeetupPoint(name: 'Depan Pintu', detail: 'Gerbang barat'),
    MeetupPoint(name: 'Lobi Gedung', detail: 'Lantai dasar'),
  ];

  final bool notifChat;
  final bool notifCod;
  final bool notifPosts;
  final bool anonymousByDefault;

  /// Dibaca aplikasi lewat [themePrefProvider] (lihat core/theme/dark_filter.dart).
  final ThemePref themePref;
  final AppLanguage language;
  final ChatAudience chatAudience;
  final List<String> quickReplies;
  final List<MeetupPoint> meetupPoints;

  ProfileSettings copyWith({
    bool? notifChat,
    bool? notifCod,
    bool? notifPosts,
    bool? anonymousByDefault,
    ThemePref? themePref,
    AppLanguage? language,
    ChatAudience? chatAudience,
    List<String>? quickReplies,
    List<MeetupPoint>? meetupPoints,
  }) {
    return ProfileSettings(
      notifChat: notifChat ?? this.notifChat,
      notifCod: notifCod ?? this.notifCod,
      notifPosts: notifPosts ?? this.notifPosts,
      anonymousByDefault: anonymousByDefault ?? this.anonymousByDefault,
      themePref: themePref ?? this.themePref,
      language: language ?? this.language,
      chatAudience: chatAudience ?? this.chatAudience,
      quickReplies: quickReplies ?? this.quickReplies,
      meetupPoints: meetupPoints ?? this.meetupPoints,
    );
  }
}

/// Pengaturan lokal (di memori) sampai tabel pengaturan di backend tersedia.
/// Saat integrasi, ganti isi method dengan pemanggilan repository.
class ProfileSettingsController extends Notifier<ProfileSettings> {
  @override
  ProfileSettings build() {
    Future.microtask(_loadAudience);
    return const ProfileSettings();
  }

  /// Privasi DM tersimpan di server (kolom profiles.dm_privacy: all / none).
  Future<void> _loadAudience() async {
    try {
      final enabled = await ref.read(dmRepositoryProvider).loadDmEnabled();
      if (!ref.mounted) return;
      state = state.copyWith(
        chatAudience: enabled ? ChatAudience.everyone : ChatAudience.nobody,
      );
    } catch (_) {
      // Tetap memakai nilai bawaan bila gagal dimuat.
    }
  }

  void setNotifChat(bool v) => state = state.copyWith(notifChat: v);
  void setNotifCod(bool v) => state = state.copyWith(notifCod: v);
  void setNotifPosts(bool v) => state = state.copyWith(notifPosts: v);
  void setAnonymousByDefault(bool v) =>
      state = state.copyWith(anonymousByDefault: v);
  void setThemePref(ThemePref v) => state = state.copyWith(themePref: v);
  void setLanguage(AppLanguage v) => state = state.copyWith(language: v);
  void setChatAudience(ChatAudience v) {
    final before = state.chatAudience;
    state = state.copyWith(chatAudience: v);
    Future<void>(() async {
      try {
        await ref
            .read(dmRepositoryProvider)
            .setDmEnabled(v == ChatAudience.everyone);
      } catch (_) {
        // Gagal tersimpan: kembalikan pilihan lama.
        if (ref.mounted) state = state.copyWith(chatAudience: before);
      }
    });
  }

  // ----- chat cepat -----

  bool get canAddQuickReply =>
      state.quickReplies.length < ProfileSettings.maxQuickReplies;

  void addQuickReply(String text) {
    final t = text.trim();
    if (t.isEmpty || !canAddQuickReply) {
      return;
    }
    state = state.copyWith(quickReplies: [...state.quickReplies, t]);
  }

  void editQuickReply(int index, String text) {
    final t = text.trim();
    if (t.isEmpty || index < 0 || index >= state.quickReplies.length) {
      return;
    }
    final list = [...state.quickReplies]..[index] = t;
    state = state.copyWith(quickReplies: list);
  }

  void removeQuickReply(int index) {
    if (index < 0 || index >= state.quickReplies.length) {
      return;
    }
    final list = [...state.quickReplies]..removeAt(index);
    state = state.copyWith(quickReplies: list);
  }

  void reorderQuickReply(int oldIndex, int newIndex) {
    final list = [...state.quickReplies];
    if (newIndex > oldIndex) {
      newIndex -= 1;
    }
    list.insert(newIndex, list.removeAt(oldIndex));
    state = state.copyWith(quickReplies: list);
  }

  // ----- titik temu -----

  void editMeetupPoint(int index, MeetupPoint point) {
    if (index < 0 || index >= state.meetupPoints.length) {
      return;
    }
    final list = [...state.meetupPoints]..[index] = point;
    state = state.copyWith(meetupPoints: list);
  }

  void removeMeetupPoint(int index) {
    if (index < 0 || index >= state.meetupPoints.length) {
      return;
    }
    final list = [...state.meetupPoints]..removeAt(index);
    state = state.copyWith(meetupPoints: list);
  }

  void makePrimaryMeetupPoint(int index) {
    if (index <= 0 || index >= state.meetupPoints.length) {
      return;
    }
    final list = [...state.meetupPoints];
    final p = list.removeAt(index);
    state = state.copyWith(meetupPoints: [p, ...list]);
  }
}

final profileSettingsProvider =
    NotifierProvider<ProfileSettingsController, ProfileSettings>(
      ProfileSettingsController.new,
    );

/// Pilihan tema yang dipakai aplikasi (Terang / Gelap / Sistem).
final themePrefProvider = Provider<ThemePref>(
  (ref) => ref.watch(profileSettingsProvider.select((s) => s.themePref)),
);
