import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import 'package:wts/core/supabase/failure.dart';
import 'package:wts/core/utils/format.dart';
import 'package:wts/features/moderation/data/report_repository.dart';
import 'package:wts/features/moderation/domain/moderation_action.dart';
import 'package:wts/features/moderation/domain/report.dart';
import 'package:wts/features/moderation/domain/report_case.dart';

/// Pelaporan & moderasi online.
///
/// - Pelapor: insert ke `reports` (hanya kolom yang di-GRANT; snapshot,
///   `target_user_id`, dan auto-hide diurus trigger server).
/// - Staf: baca lewat view `reports_staff` (kolom disebut satu per satu,
///   tanpa identitas pelapor), tindakan lewat RPC `moderate_action`.
/// - Banding: `appeals` (kirim sendiri), putusan lewat RPC `decide_appeal`.
/// Semua pengecekan peran ada di server; aplikasi hanya menampilkan.
class SupabaseReportRepository implements ReportRepository {
  SupabaseReportRepository(this._client, {required String meId})
    : _meId = meId;

  final sb.SupabaseClient _client;
  final String _meId;

  /// Id akun saat ini. Akun yang ditangguhkan/diblokir belum punya profil di
  /// AuthController (dianggap belum masuk), tetapi sesi Supabase-nya masih ada,
  /// sehingga banding tetap bisa dikirim lewat id sesi.
  String get _me => _meId.isNotEmpty
      ? _meId
      : (_client.auth.currentUser?.id ?? '');

  static const _cols =
      'id, target_type, target_id, target_user_id, reason, note, snapshot, '
      'status, action, handled_by, handled_at, created_at';

  // ---------------------------------------------------------------------------
  // Pelapor
  // ---------------------------------------------------------------------------

  @override
  Future<void> submit({
    required ReportTarget target,
    required String targetId,
    required ReportReason reason,
    String? note,
  }) async {
    try {
      if (_me.isEmpty) {
        throw const ReportException('Silakan masuk dulu.', code: 'forbidden');
      }
      final id = await _resolveTargetId(target, targetId);
      final n = note?.trim();
      await _client.from('reports').insert({
        'reporter_id': _me,
        'target_type': target.name,
        'target_id': id,
        'reason': reason.dbValue,
        if (n != null && n.isNotEmpty) 'note': n,
      });
    } catch (e) {
      throw _wrap(e);
    }
  }

  /// Laporan akun dikirim dari layar yang hanya tahu username.
  Future<String> _resolveTargetId(ReportTarget target, String id) async {
    if (target != ReportTarget.user || isUuid(id)) return id;
    final row = await _client
        .from('profiles_public')
        .select('id')
        .eq('username', id)
        .maybeSingle();
    final found = row?['id'];
    if (found == null) {
      throw const ReportException(
        'Akun tidak ditemukan.',
        code: 'not_found',
      );
    }
    return '$found';
  }

  // ---------------------------------------------------------------------------
  // Antrean staf
  // ---------------------------------------------------------------------------

  @override
  Future<List<ReportCase>> fetchQueue({
    bool handled = false,
    ReportTarget? target,
  }) async {
    try {
      var q = _client.from('reports_staff').select(_cols);
      q = handled ? q.neq('status', 'pending') : q.eq('status', 'pending');
      if (target != null) q = q.eq('target_type', target.name);
      final rows = List<Map<String, dynamic>>.from(
        await q.order('created_at', ascending: false).limit(300) as List,
      );
      final cases = await _build(rows);
      if (handled) {
        cases.sort(
          (a, b) => (b.handledAt ?? b.lastReportedAt).compareTo(
            a.handledAt ?? a.lastReportedAt,
          ),
        );
        return cases.take(100).toList();
      }
      cases.sort((a, b) {
        final p = b.priority.compareTo(a.priority);
        return p != 0 ? p : b.lastReportedAt.compareTo(a.lastReportedAt);
      });
      return cases;
    } catch (e) {
      throw _wrap(e);
    }
  }

  @override
  Future<ReportCase> getCase(String id) async {
    try {
      final key = parseCaseId(id);
      if (key == null) {
        throw const ReportException('Laporan tidak ditemukan', code: 'not_found');
      }
      final rows = List<Map<String, dynamic>>.from(
        await _client
                .from('reports_staff')
                .select(_cols)
                .eq('target_type', key.target.name)
                .eq('target_id', key.targetId)
                .order('created_at', ascending: false)
                .limit(100)
            as List,
      );
      final cases = await _build(rows);
      if (cases.isEmpty) {
        throw const ReportException('Laporan tidak ditemukan', code: 'not_found');
      }
      // Yang menunggu didahulukan; kalau tidak ada, yang terakhir ditangani.
      final pending = cases.where((c) => !c.status.isHandled);
      if (pending.isNotEmpty) return pending.first;
      cases.sort(
        (a, b) => (b.handledAt ?? b.lastReportedAt).compareTo(
          a.handledAt ?? a.lastReportedAt,
        ),
      );
      return cases.first;
    } catch (e) {
      throw _wrap(e);
    }
  }

  @override
  Future<int> pendingCount() async {
    try {
      final rows = List<Map<String, dynamic>>.from(
        await _client
                .from('reports_staff')
                .select('target_type, target_id')
                .eq('status', 'pending')
                .limit(1000)
            as List,
      );
      return {for (final r in rows) '${r['target_type']}:${r['target_id']}'}
          .length;
    } catch (e) {
      throw _wrap(e);
    }
  }

  @override
  Future<ReportCase> moderate({
    required String caseId,
    required ModerationAction action,
    String? reason,
  }) async {
    try {
      final code = serverActionOf(action);
      if (code == null) {
        throw const ReportException(
          'Aksi ini belum tersedia di server.',
          code: 'unsupported',
        );
      }
      final key = parseCaseId(caseId);
      if (key == null) {
        throw const ReportException('Laporan tidak ditemukan', code: 'not_found');
      }
      final pending = await _client
          .from('reports_staff')
          .select('id')
          .eq('target_type', key.target.name)
          .eq('target_id', key.targetId)
          .eq('status', 'pending')
          .limit(1)
          .maybeSingle();
      if (pending == null) {
        throw const ReportException(
          'Laporan ini sudah ditangani',
          code: 'already_handled',
        );
      }
      final note = reason?.trim();
      await _client.rpc<void>(
        'moderate_action',
        params: {
          'p_report': pending['id'],
          'p_action': code,
          'p_note': note == null || note.isEmpty ? null : note,
        },
      );
      final c = await getCase(caseId);
      // Catatan alasan tidak disimpan di tabel laporan (hanya di audit log).
      return c;
    } catch (e) {
      throw _wrap(e);
    }
  }

  @override
  Future<String> revealAuthor(String caseId) async {
    try {
      final key = parseCaseId(caseId);
      if (key == null) {
        throw const ReportException('Laporan tidak ditemukan', code: 'not_found');
      }
      final c = await getCase(caseId);
      String? postId;
      if (key.target == ReportTarget.post) {
        postId = key.targetId;
      } else if (key.target == ReportTarget.comment) {
        postId = _postIdOfComment[caseId];
      }
      if (postId == null) {
        // Selain postingan/komentar tidak pernah anonim.
        final name = c.content.authorUsername;
        if (name == null) {
          throw const ReportException('Penulis tidak diketahui', code: 'not_found');
        }
        return name;
      }
      final uid = await _client.rpc<dynamic>(
        'admin_reveal_author',
        params: {'p_post': postId},
      );
      final row = await _client
          .from('profiles')
          .select('username')
          .eq('id', '$uid')
          .maybeSingle();
      final name = row?['username'];
      if (name == null) {
        throw const ReportException('Penulis tidak diketahui', code: 'not_found');
      }
      return '$name';
    } catch (e) {
      throw _wrap(e);
    }
  }

  /// id komentar -> id postingannya (diisi saat membangun kasus komentar).
  final Map<String, String> _postIdOfComment = {};

  @override
  Future<List<AuditEntry>> fetchAuditLog() async {
    try {
      final rows = List<Map<String, dynamic>>.from(
        await _client
                .from('audit_logs')
                .select('id, actor_id, action, target_type, target_id, detail, created_at')
                .order('created_at', ascending: false)
                .limit(100)
            as List,
      );
      final names = await _usernames({
        for (final r in rows)
          if (r['actor_id'] != null) '${r['actor_id']}',
      });
      return [
        for (final r in rows)
          AuditEntry(
            actor: names['${r['actor_id']}'] ?? 'sistem',
            action: '${r['action']}',
            target: r['target_type'] == null
                ? '-'
                : '${r['target_type']}:${r['target_id']}',
            detail: r['detail'] is Map ? '${(r['detail'] as Map)['note'] ?? ''}' : null,
            createdAt: DateTime.parse('${r['created_at']}').toLocal(),
          ),
      ];
    } catch (e) {
      throw _wrap(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Banding
  // ---------------------------------------------------------------------------

  @override
  Future<void> submitAppeal({
    required String message,
    String? accountLabel,
  }) async {
    try {
      if (_me.isEmpty) {
        throw const ReportException('Silakan masuk dulu.', code: 'forbidden');
      }
      // Kaitkan dengan laporan di balik pembatasan terakhir (kalau ada).
      String? reportId;
      try {
        final s = await _client
            .from('user_strikes')
            .select('report_id')
            .eq('user_id', _me)
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();
        reportId = s?['report_id'] == null ? null : '${s!['report_id']}';
      } catch (_) {}
      await _client.from('appeals').insert({
        'user_id': _me,
        'report_id': ?reportId,
        'message': message.trim(),
      });
    } catch (e) {
      final w = _wrap(e);
      // Satu banding menunggu per akun.
      if (w.code == 'already_reported') {
        throw const ReportException(
          'Bandingmu masih ditinjau.',
          code: 'already_appealed',
        );
      }
      throw w;
    }
  }

  static const _appealCols =
      'id, user_id, message, status, created_at, decision_note, handled_at';

  @override
  Future<List<Appeal>> fetchAppeals({bool decided = false}) async {
    try {
      var q = _client.from('appeals').select(_appealCols);
      q = decided ? q.neq('status', 'pending') : q.eq('status', 'pending');
      final rows = List<Map<String, dynamic>>.from(
        await q.order('created_at', ascending: false).limit(100) as List,
      );
      final names = await _usernames({for (final r in rows) '${r['user_id']}'});
      return [for (final r in rows) appealFromRow(r, names['${r['user_id']}'])];
    } catch (e) {
      throw _wrap(e);
    }
  }

  @override
  Future<Appeal> decideAppeal({
    required String appealId,
    required bool accept,
    String? note,
  }) async {
    try {
      final n = note?.trim();
      await _client.rpc<void>(
        'decide_appeal',
        params: {
          'p_appeal': appealId,
          'p_accept': accept,
          'p_note': n == null || n.isEmpty ? null : n,
        },
      );
      final r = await _client
          .from('appeals')
          .select(_appealCols)
          .eq('id', appealId)
          .single();
      final names = await _usernames({'${r['user_id']}'});
      return appealFromRow(r, names['${r['user_id']}']);
    } catch (e) {
      throw _wrap(e);
    }
  }

  // ---------------------------------------------------------------------------
  // Bantuan
  // ---------------------------------------------------------------------------

  /// username dari id (staf boleh membaca `profiles`).
  Future<Map<String, String>> _usernames(Set<String> ids) async {
    final list = ids.where(isUuid).toList();
    if (list.isEmpty) return {};
    final rows = List<Map<String, dynamic>>.from(
      await _client.from('profiles').select('id, username').inFilter('id', list)
          as List,
    );
    return {for (final r in rows) '${r['id']}': '${r['username']}'};
  }

  Future<List<ReportCase>> _build(List<Map<String, dynamic>> rows) async {
    if (rows.isEmpty) return [];
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final r in rows) {
      final pending = r['status'] == 'pending';
      groups
          .putIfAbsent(
            '${r['target_type']}:${r['target_id']}:${pending ? 'p' : 'h'}',
            () => [],
          )
          .add(r);
    }

    // Kumpulkan id yang perlu diterjemahkan ke username, lalu satu kali query.
    final userIds = <String>{};
    final commentIds = <String>[];
    for (final g in groups.values) {
      final latest = g.first;
      final snap = _snap(latest);
      if (latest['handled_by'] != null) userIds.add('${latest['handled_by']}');
      switch (latest['target_type']) {
        case 'post':
          if (snap['is_anonymous'] != true && snap['author_id'] != null) {
            userIds.add('${snap['author_id']}');
          }
        case 'product':
          if (snap['seller_id'] != null) userIds.add('${snap['seller_id']}');
        case 'comment':
          commentIds.add('${latest['target_id']}');
          if (snap['post_id'] != null) {
            _postIdOfComment['comment:${latest['target_id']}'] =
                '${snap['post_id']}';
          }
        case 'message':
          for (final m in (snap['messages'] as List? ?? const [])) {
            if (m is Map && m['sender_id'] != null) {
              userIds.add('${m['sender_id']}');
            }
          }
      }
    }
    final names = await _usernames(userIds);

    // Penulis komentar: lewat comments_public supaya OP anonim tetap tersamar.
    final commentAuthors = <String, String>{};
    if (commentIds.isNotEmpty) {
      final cr = List<Map<String, dynamic>>.from(
        await _client
                .from('comments_public')
                .select('id, author_username')
                .inFilter('id', commentIds)
            as List,
      );
      for (final r in cr) {
        if (r['author_username'] != null) {
          commentAuthors['${r['id']}'] = '${r['author_username']}';
        }
      }
    }

    // Jumlah pelanggaran sebelumnya dari pemilik konten.
    final owners = {
      for (final g in groups.values)
        if (g.first['target_user_id'] != null) '${g.first['target_user_id']}',
    }.toList();
    final strikes = <String, int>{};
    if (owners.isNotEmpty) {
      final sr = List<Map<String, dynamic>>.from(
        await _client
                .from('user_strikes')
                .select('user_id')
                .inFilter('user_id', owners)
            as List,
      );
      for (final r in sr) {
        strikes.update('${r['user_id']}', (v) => v + 1, ifAbsent: () => 1);
      }
    }

    return [
      for (final g in groups.values)
        ?reportCaseFromRows(
          g,
          usernames: names,
          commentAuthors: commentAuthors,
          strikes: strikes,
        ),
    ];
  }

  Map<String, dynamic> _snap(Map<String, dynamic> r) {
    final s = r['snapshot'];
    return s is Map ? Map<String, dynamic>.from(s) : <String, dynamic>{};
  }

  ReportException _wrap(Object e) => wrapError(e);

  /// Ubah error apa pun menjadi [ReportException] yang dimengerti layar moderasi.
  static ReportException wrapError(Object e) {
    if (e is ReportException) return e;
    final f = e is Failure ? e : mapError(e);
    if (kDebugMode) debugPrint('[WTS] report error: ${f.code} ${f.message}');
    final code = switch (f.code) {
      'already_exists' => 'already_exists',
      'report_not_pending' => 'already_handled',
      'invalid_action' || 'invalid_data' || 'invalid_target' => 'invalid',
      'unknown' => 'network',
      final c => c,
    };
    return ReportException(
      f.code == 'already_exists' ? 'Kamu sudah melaporkan ini.' : f.message,
      code: code == 'already_exists' ? 'already_reported' : code,
    );
  }
}

// =============================================================================
// Pemetaan murni (diuji di test/report_online_test.dart)
// =============================================================================

final _uuidRe = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

bool isUuid(String s) => _uuidRe.hasMatch(s);

/// `post:uuid` -> (post, uuid). Null kalau bentuknya salah.
({ReportTarget target, String targetId})? parseCaseId(String id) {
  final i = id.indexOf(':');
  if (i <= 0) return null;
  final name = id.substring(0, i);
  final tid = id.substring(i + 1);
  final t = ReportTarget.values.where((v) => v.name == name);
  if (t.isEmpty || !isUuid(tid)) return null;
  return (target: t.first, targetId: tid);
}

/// Nama aksi di server (`moderate_action`). Null = server belum punya.
String? serverActionOf(ModerationAction a) => switch (a) {
  ModerationAction.dismiss => 'dismiss',
  ModerationAction.hide => 'hide',
  ModerationAction.delete => 'delete',
  ModerationAction.warn => 'warn',
  ModerationAction.suspend3 => 'suspend_3',
  ModerationAction.suspend7 => 'suspend_7',
  ModerationAction.suspend30 => 'suspend_30',
  ModerationAction.ban => 'ban',
  ModerationAction.mute1 => 'mute_1',
  ModerationAction.mute3 => 'mute_3',
  ModerationAction.mute7 => 'mute_7',
  _ => null,
};

ModerationAction? actionFromServer(String? s) => switch (s) {
  'dismiss' => ModerationAction.dismiss,
  'hide' => ModerationAction.hide,
  'delete' => ModerationAction.delete,
  'warn' => ModerationAction.warn,
  'suspend_3' => ModerationAction.suspend3,
  'suspend_7' => ModerationAction.suspend7,
  'suspend_30' => ModerationAction.suspend30,
  'ban' => ModerationAction.ban,
  'mute_1' => ModerationAction.mute1,
  'mute_3' => ModerationAction.mute3,
  'mute_7' => ModerationAction.mute7,
  _ => null,
};

ReportReason _reasonOf(Object? v) => ReportReason.values.firstWhere(
  (r) => r.dbValue == '$v',
  orElse: () => ReportReason.other,
);

const _staffNote = 'tindakan staf langsung';

Appeal appealFromRow(Map<String, dynamic> r, String? username) => Appeal(
  id: '${r['id']}',
  message: '${r['message']}',
  createdAt: DateTime.parse('${r['created_at']}').toLocal(),
  accountLabel: username == null ? null : '@$username',
  status: switch (r['status']) {
    'accepted' => AppealStatus.accepted,
    'rejected' => AppealStatus.rejected,
    _ => AppealStatus.pending,
  },
  decidedAt: r['handled_at'] == null
      ? null
      : DateTime.parse('${r['handled_at']}').toLocal(),
  note: r['decision_note'] as String?,
);

/// Satu kasus dari semua baris `reports_staff` untuk satu target dan satu
/// keadaan (semua menunggu, atau semua sudah ditangani). Baris pertama harus
/// yang terbaru. Null kalau [rows] kosong.
ReportCase? reportCaseFromRows(
  List<Map<String, dynamic>> rows, {
  required Map<String, String> usernames,
  required Map<String, String> commentAuthors,
  required Map<String, int> strikes,
}) {
  if (rows.isEmpty) return null;
  final latest = rows.first;
  final target = ReportTarget.values.firstWhere(
    (t) => t.name == '${latest['target_type']}',
  );
  final tid = '${latest['target_id']}';
  final pending = latest['status'] == 'pending';
  final snap = latest['snapshot'] is Map
      ? Map<String, dynamic>.from(latest['snapshot'] as Map)
      : <String, dynamic>{};

  final reasons = <ReportReason, int>{};
  final notes = <String>[];
  DateTime? first;
  DateTime? last;
  for (final r in rows) {
    final reason = _reasonOf(r['reason']);
    reasons.update(reason, (v) => v + 1, ifAbsent: () => 1);
    final n = r['note'];
    if (n is String && n.trim().isNotEmpty && n != _staffNote) notes.add(n);
    final at = DateTime.parse('${r['created_at']}').toLocal();
    if (first == null || at.isBefore(first)) first = at;
    if (last == null || at.isAfter(last)) last = at;
  }

  final action = pending ? null : actionFromServer(latest['action'] as String?);
  final handledAtRaw = latest['handled_at'];
  final ownerStrikes = strikes['${latest['target_user_id']}'] ?? 0;
  final thr = target == ReportTarget.product && reasons.containsKey(ReportReason.scam)
      ? 2
      : 3;
  final status = pending
      ? ReportStatus.pending
      : (rows.any((r) => r['status'] == 'resolved')
            ? ReportStatus.resolved
            : ReportStatus.dismissed);

  return ReportCase(
    target: target,
    targetId: tid,
    status: status,
    reportCount: rows.length,
    reasons: reasons,
    notes: notes,
    firstReportedAt: first!,
    lastReportedAt: last!,
    content: contentFromSnapshot(
      target,
      snap,
      tid,
      usernames: usernames,
      commentAuthors: commentAuthors,
    ),
    autoHidden: pending && rows.length >= thr && target != ReportTarget.user && target != ReportTarget.message,
    priorViolations: math.max(
      0,
      ownerStrikes - ((action?.countsAsViolation ?? false) ? 1 : 0),
    ),
    handledAt: handledAtRaw == null
        ? null
        : DateTime.parse('$handledAtRaw').toLocal(),
    handledBy: latest['handled_by'] == null
        ? null
        : usernames['${latest['handled_by']}'],
    action: action,
  );
}

String _short(String s, int n) => s.length <= n ? s : '${s.substring(0, n)}...';

ReportedContent contentFromSnapshot(
  ReportTarget target,
  Map<String, dynamic> s,
  String targetId, {
  required Map<String, String> usernames,
  required Map<String, String> commentAuthors,
}) {
  final created = s['created_at'] == null
      ? null
      : DateTime.tryParse('${s['created_at']}')?.toLocal();
  int count(Object? v) => v is List ? v.length : 0;

  switch (target) {
    case ReportTarget.post:
      final anon = s['is_anonymous'] == true;
      return ReportedContent(
        body: '${s['caption'] ?? ''}',
        isAnonymous: anon,
        authorUsername: anon ? null : usernames['${s['author_id']}'],
        imageCount: count(s['images']),
        createdAt: created,
      );
    case ReportTarget.comment:
      final name = commentAuthors[targetId];
      return ReportedContent(
        body: '${s['body'] ?? ''}',
        // Penulis tidak ditemukan di tampilan publik = anggap anonim (aman).
        isAnonymous: name == null,
        authorUsername: name,
        createdAt: created,
      );
    case ReportTarget.product:
      final price = s['price'];
      final cond = s['condition'] == 'new' ? 'Baru' : 'Second';
      final kind = s['listing_type'] == 'rent' ? 'Sewa' : 'Jual';
      return ReportedContent(
        title: '${s['title'] ?? ''}',
        body: '${s['description'] ?? ''}',
        authorUsername: usernames['${s['seller_id']}'],
        imageCount: count(s['images']),
        meta: price is num ? '$kind - ${formatRp(price)} - $cond' : '$kind - $cond',
        createdAt: created,
      );
    case ReportTarget.user:
      final u = s['username'];
      return ReportedContent(
        title: u == null ? null : '@$u',
        body: '${s['bio'] ?? ''}',
        authorUsername: u == null ? null : '$u',
        createdAt: created,
      );
    case ReportTarget.message:
      final msgs = [
        for (final m in (s['messages'] as List? ?? const []))
          if (m is Map && m['type'] != 'system') Map<String, dynamic>.from(m),
      ];
      String text(Map<String, dynamic> m) => switch (m['type']) {
        'image' => '[gambar]',
        'location' => '[lokasi]',
        'contact' => '[kontak]',
        _ => '${m['body'] ?? ''}',
      };
      String who(Map<String, dynamic> m) =>
          usernames['${m['sender_id']}'] ?? 'pengguna';
      final tid = '${s['target'] ?? targetId}';
      final hit = msgs.where((m) => '${m['id']}' == tid);
      final target0 = hit.isEmpty ? null : hit.first;
      return ReportedContent(
        body: target0 == null ? '' : _short(text(target0), 300),
        authorUsername: target0 == null ? null : usernames['${target0['sender_id']}'],
        lines: [for (final m in msgs) '${who(m)}: ${_short(text(m), 90)}'],
        createdAt: target0 == null || target0['created_at'] == null
            ? null
            : DateTime.tryParse('${target0['created_at']}')?.toLocal(),
      );
  }
}
