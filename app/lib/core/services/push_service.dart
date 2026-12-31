import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import 'package:wts/core/supabase/supabase_providers.dart';
import 'package:wts/features/notifications/data/supabase_notification_repository.dart';

/// Push notification (Firebase Cloud Messaging) di sisi aplikasi.
///
/// Alur:
/// 1. Setelah masuk: minta izin notifikasi, ambil token FCM, lalu daftarkan
///    ke server lewat RPC `register_device_token` (tabel `device_tokens`).
/// 2. Server (trigger `trg_push_notification` + Edge Function `send_push`)
///    mengirim push ke token itu. Push tampil oleh sistem Android saat
///    aplikasi di latar belakang / tertutup; saat aplikasi terbuka, daftar
///    Notifikasi sudah diperbarui lewat realtime, jadi tidak ada banner ganda.
/// 3. Ketuk push → [onOpenRoute] dipanggil dengan rute tujuan.
/// 4. Setelah keluar: token perangkat dihapus (deleteToken) supaya push akun
///    lama tidak masuk ke perangkat ini.
///
/// Semua langkah aman gagal: kalau Firebase belum terpasang
/// (`google-services.json` tidak ada), di web, atau izin ditolak, aplikasi
/// tetap jalan normal tanpa push.
class PushService {
  PushService(this._client);

  final sb.SupabaseClient _client;

  /// Diisi oleh aplikasi: membuka rute tujuan notifikasi.
  void Function(String route)? onOpenRoute;

  bool _initTried = false;
  bool _ready = false;
  StreamSubscription<String>? _refreshSub;
  StreamSubscription<RemoteMessage>? _openedSub;

  bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  String get _platform =>
      defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';

  Future<bool> _ensureInit() async {
    if (_initTried) return _ready;
    _initTried = true;
    try {
      await Firebase.initializeApp();
      _ready = true;
    } catch (e) {
      if (kDebugMode) debugPrint('[WTS] push: Firebase belum siap: $e');
    }
    return _ready;
  }

  /// Dipanggil sekali tiap status berubah menjadi "sudah masuk".
  Future<void> onSignedIn() async {
    if (!_supported) return;
    try {
      if (!await _ensureInit()) return;
      final fm = FirebaseMessaging.instance;
      final perm = await fm.requestPermission();
      if (perm.authorizationStatus == AuthorizationStatus.denied) {
        if (kDebugMode) debugPrint('[WTS] push: izin notifikasi ditolak');
        return;
      }
      final token = await fm.getToken();
      if (token != null) await _register(token);

      await _refreshSub?.cancel();
      _refreshSub = fm.onTokenRefresh.listen((t) => unawaited(_register(t)));

      _openedSub ??= FirebaseMessaging.onMessageOpenedApp.listen(_handleTap);
      final initial = await fm.getInitialMessage();
      if (initial != null) {
        // Aplikasi dibuka dari push saat tertutup: tunggu router siap.
        Future<void>.delayed(
          const Duration(milliseconds: 800),
          () => _handleTap(initial),
        );
      }
    } catch (e) {
      if (kDebugMode) debugPrint('[WTS] push: gagal mulai: $e');
    }
  }

  /// Dipanggil SEBELUM keluar (masih terautentikasi): hapus baris token
  /// perangkat ini di server, lalu batalkan token di perangkat. Gagal = diam.
  Future<void> onBeforeSignOut() async {
    if (!_supported || !_ready) return;
    try {
      final fm = FirebaseMessaging.instance;
      final token = await fm.getToken().timeout(const Duration(seconds: 3));
      if (token != null) {
        await _client
            .from('device_tokens')
            .delete()
            .eq('fcm_token', token)
            .timeout(const Duration(seconds: 3));
      }
    } catch (e) {
      if (kDebugMode) debugPrint('[WTS] push: gagal hapus token server: $e');
    }
  }

  /// Dipanggil saat status berubah dari "sudah masuk" ke keluar.
  Future<void> onSignedOut() async {
    await _refreshSub?.cancel();
    _refreshSub = null;
    if (!_supported || !_ready) return;
    try {
      await FirebaseMessaging.instance.deleteToken();
    } catch (e) {
      if (kDebugMode) debugPrint('[WTS] push: gagal hapus token: $e');
    }
  }

  Future<void> _register(String token) async {
    try {
      await _client.rpc<void>(
        'register_device_token',
        params: {'p_token': token, 'p_platform': _platform},
      );
    } catch (e) {
      if (kDebugMode) debugPrint('[WTS] push: gagal daftar token: $e');
    }
  }

  Future<void> _handleTap(RemoteMessage m) async {
    final data = Map<String, dynamic>.from(m.data);
    final route = pushRouteFromData(data);
    final id = data['notification_id'];
    if (id != null && id.isNotEmpty) {
      try {
        await _client
            .from('notifications')
            .update({'is_read': true})
            .eq('id', id);
      } catch (_) {
        // Tidak kritis.
      }
    }
    if (route != null) onOpenRoute?.call(route);
  }
}

/// Rute tujuan dari data push (`type`, `chat_id`, `post_id`, dst.). Memakai
/// pemetaan yang sama dengan daftar Notifikasi, jadi ketuk push dan ketuk
/// kartu di daftar selalu membuka tempat yang sama. Null = tidak ada tujuan.
@visibleForTesting
String? pushRouteFromData(Map<String, dynamic> data) {
  final type = data['type'];
  if (type == null) return null;
  return notificationFromRow({
    'id': data['notification_id'] ?? 'push',
    'type': type,
    'payload': data,
    'is_read': false,
    'created_at': DateTime.now().toUtc().toIso8601String(),
  })?.route;
}

final pushServiceProvider = Provider<PushService>(
  (ref) => PushService(ref.watch(supabaseProvider)),
);
