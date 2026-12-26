import 'package:flutter_test/flutter_test.dart';
import 'package:wts/features/moderation/data/supabase_report_repository.dart';
import 'package:wts/features/moderation/domain/moderation_action.dart';
import 'package:wts/features/moderation/domain/report.dart';
import 'package:wts/features/moderation/domain/report_case.dart';

const _u1 = '00000000-0000-0000-0000-000000000c03';
const _p1 = '00000000-0000-0000-0000-000000000d01';
const _c1 = '00000000-0000-0000-0000-000000000e01';

Map<String, dynamic> row({
  required String type,
  required String id,
  String reason = 'spam',
  String status = 'pending',
  String? note,
  String? action,
  Map<String, dynamic>? snapshot,
  String at = '2026-12-21T05:00:00Z',
}) => {
  'id': 'r-$at',
  'target_type': type,
  'target_id': id,
  'target_user_id': _u1,
  'reason': reason,
  'note': note,
  'snapshot': snapshot,
  'status': status,
  'action': action,
  'handled_by': null,
  'handled_at': status == 'pending' ? null : at,
  'created_at': at,
};

void main() {
  test('parseCaseId', () {
    final k = parseCaseId('post:$_p1')!;
    expect(k.target, ReportTarget.post);
    expect(k.targetId, _p1);
    expect(parseCaseId('post:bukan-uuid'), isNull);
    expect(parseCaseId('lain:$_p1'), isNull);
    expect(parseCaseId('tanpa-titik-dua'), isNull);
  });

  test('aksi: peta ke server, termasuk bisu', () {
    expect(serverActionOf(ModerationAction.suspend30), 'suspend_30');
    expect(serverActionOf(ModerationAction.dismiss), 'dismiss');
    expect(serverActionOf(ModerationAction.mute1), 'mute_1');
    expect(serverActionOf(ModerationAction.mute3), 'mute_3');
    expect(serverActionOf(ModerationAction.mute7), 'mute_7');
    expect(actionFromServer('mute_3'), ModerationAction.mute3);
    expect(actionFromServer('suspend_7'), ModerationAction.suspend7);
    expect(actionFromServer('apa-saja'), isNull);
  });

  group('reportCaseFromRows', () {
    test('postingan anonim: username tidak muncul, laporan dihitung', () {
      final c = reportCaseFromRows(
        [
          row(
            type: 'post',
            id: _p1,
            note: 'iklan terus',
            at: '2026-12-21T06:00:00Z',
            snapshot: {
              'caption': 'jual ini itu',
              'is_anonymous': true,
              'author_id': _u1,
              'images': ['a.jpg', 'b.jpg'],
            },
          ),
          row(type: 'post', id: _p1, reason: 'scam'),
          row(type: 'post', id: _p1, note: 'tindakan staf langsung'),
        ],
        usernames: {_u1: 'penulis'},
        commentAuthors: {},
        strikes: {_u1: 2},
      )!;
      expect(c.id, 'post:$_p1');
      expect(c.status, ReportStatus.pending);
      expect(c.reportCount, 3);
      expect(c.reasons[ReportReason.spam], 2);
      expect(c.reasons[ReportReason.scam], 1);
      expect(c.notes, ['iklan terus']);
      expect(c.content.isAnonymous, isTrue);
      expect(c.content.authorUsername, isNull);
      expect(c.content.imageCount, 2);
      expect(c.autoHidden, isTrue);
      expect(c.priorViolations, 2);
      expect(c.firstReportedAt.isBefore(c.lastReportedAt), isTrue);
    });

    test('komentar tanpa data publik dianggap anonim (aman)', () {
      final snap = {'body': 'kata kasar', 'author_id': _u1};
      final anon = reportCaseFromRows(
        [row(type: 'comment', id: _c1, snapshot: snap)],
        usernames: {},
        commentAuthors: {},
        strikes: {},
      )!;
      expect(anon.content.isAnonymous, isTrue);
      expect(anon.content.authorUsername, isNull);
      final known = reportCaseFromRows(
        [row(type: 'comment', id: _c1, snapshot: snap)],
        usernames: {},
        commentAuthors: {_c1: 'budi'},
        strikes: {},
      )!;
      expect(known.content.authorUsername, 'budi');
      expect(known.content.isAnonymous, isFalse);
    });

    test('barang: judul, meta harga, penjual', () {
      final c = reportCaseFromRows(
        [
          row(
            type: 'product',
            id: 'bbbbbbbb-0000-0000-0000-000000000001',
            reason: 'scam',
            snapshot: {
              'title': 'Multimeter',
              'description': 'masih bagus',
              'price': 45000,
              'condition': 'used',
              'listing_type': 'sell',
              'seller_id': _u1,
              'images': ['x.jpg'],
            },
          ),
        ],
        usernames: {_u1: 'penjual'},
        commentAuthors: {},
        strikes: {},
      )!;
      expect(c.content.title, 'Multimeter');
      expect(c.content.authorUsername, 'penjual');
      expect(c.content.meta, contains('45.000'));
      expect(c.content.meta, contains('Second'));
      expect(c.autoHidden, isFalse); // satu laporan < ambang 2
    });

    test('pesan: 20 pesan terakhir jadi baris, pesan sistem dilewati', () {
      final c = reportCaseFromRows(
        [
          row(
            type: 'message',
            id: 'm2',
            snapshot: {
              'target': 'm2',
              'messages': [
                {'id': 'm1', 'sender_id': _u1, 'type': 'text', 'body': 'halo'},
                {'id': 's', 'sender_id': null, 'type': 'system', 'body': ''},
                {'id': 'm2', 'sender_id': _u1, 'type': 'image', 'body': null},
              ],
            },
          ),
        ],
        usernames: {_u1: 'pengirim'},
        commentAuthors: {},
        strikes: {},
      )!;
      expect(c.content.lines, ['pengirim: halo', 'pengirim: [gambar]']);
      expect(c.content.body, '[gambar]');
      expect(c.content.authorUsername, 'pengirim');
      expect(c.autoHidden, isFalse);
    });

    test('kasus selesai: aksi terbaca, pelanggaran tidak dihitung dobel', () {
      final c = reportCaseFromRows(
        [
          row(
            type: 'user',
            id: _u1,
            status: 'resolved',
            action: 'warn',
            snapshot: {'username': 'penulis', 'bio': 'hai'},
          ),
        ],
        usernames: {},
        commentAuthors: {},
        strikes: {_u1: 1},
      )!;
      expect(c.status, ReportStatus.resolved);
      expect(c.action, ModerationAction.warn);
      expect(c.priorViolations, 0);
      expect(c.handledAt, isNotNull);
      expect(c.content.title, '@penulis');
    });

    test('kosong = null; ditolak = dismissed', () {
      expect(
        reportCaseFromRows([], usernames: {}, commentAuthors: {}, strikes: {}),
        isNull,
      );
      final c = reportCaseFromRows(
        [row(type: 'post', id: _p1, status: 'rejected', action: 'dismiss')],
        usernames: {},
        commentAuthors: {},
        strikes: {},
      )!;
      expect(c.status, ReportStatus.dismissed);
    });
  });

  test('appealFromRow', () {
    final a = appealFromRow({
      'id': 'a1',
      'user_id': _u1,
      'message': 'saya tidak melakukannya',
      'status': 'accepted',
      'created_at': '2026-12-21T05:00:00Z',
      'handled_at': '2026-12-21T07:00:00Z',
      'decision_note': 'diterima',
    }, 'budi');
    expect(a.accountLabel, '@budi');
    expect(a.status, AppealStatus.accepted);
    expect(a.note, 'diterima');
    expect(a.decidedAt, isNotNull);
  });
}
