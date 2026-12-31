import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import 'package:wts/core/supabase/failure.dart';

/// Satu pesan "Hubungi admin".
class AdminMessage {
  const AdminMessage({
    required this.id,
    required this.username,
    required this.topic,
    required this.body,
    required this.createdAt,
    this.deviceInfo,
    this.handledAt,
  });

  final String id;
  final String username;
  final String topic;
  final String body;
  final String? deviceInfo;
  final DateTime createdAt;
  final DateTime? handledAt;

  bool get isHandled => handledAt != null;
}

/// Pesan "Hubungi admin" di database: kirim lewat RPC `send_admin_message`,
/// dibaca hanya oleh admin (RLS), ditandai selesai lewat
/// `handle_admin_message`. Melempar [Failure].
class AdminMessageRepository {
  AdminMessageRepository(this._client);

  final sb.SupabaseClient _client;

  Future<T> _guard<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on Failure {
      rethrow;
    } catch (e) {
      throw mapError(e);
    }
  }

  Future<void> send({
    required String topic,
    required String body,
    String? deviceInfo,
  }) => _guard(() async {
    await _client.rpc(
      'send_admin_message',
      params: {
        'p_topic': topic,
        'p_body': body,
        'p_device_info': deviceInfo,
      },
    );
  });

  /// 100 pesan terbaru; yang belum selesai di atas.
  Future<List<AdminMessage>> fetch() => _guard(() async {
    final rows = await _client
        .from('admin_messages')
        .select(
          'id, topic, body, device_info, handled_at, created_at, '
          'sender:profiles!admin_messages_user_id_fkey(username)',
        )
        .order('handled_at', ascending: false, nullsFirst: true)
        .order('created_at', ascending: false)
        .limit(100);
    return [
      for (final r in rows)
        AdminMessage(
          id: r['id'] as String,
          username: (r['sender'] as Map?)?['username'] as String? ?? '-',
          topic: r['topic'] as String,
          body: r['body'] as String,
          deviceInfo: r['device_info'] as String?,
          createdAt: DateTime.parse(r['created_at'] as String).toLocal(),
          handledAt: r['handled_at'] == null
              ? null
              : DateTime.parse(r['handled_at'] as String).toLocal(),
        ),
    ];
  });

  Future<int> pendingCount() => _guard(() async {
    final rows = await _client
        .from('admin_messages')
        .select('id')
        .isFilter('handled_at', null)
        .limit(100);
    return rows.length;
  });

  Future<void> setHandled(String id, bool done) => _guard(() async {
    await _client.rpc(
      'handle_admin_message',
      params: {'p_id': id, 'p_done': done},
    );
  });
}
