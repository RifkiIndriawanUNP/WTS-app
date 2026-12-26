import 'package:flutter_test/flutter_test.dart';
import 'package:wts/core/services/push_service.dart';

void main() {
  group('pushRouteFromData', () {
    test('pesan market membuka chat market', () {
      expect(
        pushRouteFromData({'type': 'message', 'chat_type': 'market', 'chat_id': 'c1'}),
        '/chat/market/c1',
      );
    });

    test('pesan DM membuka chat DM', () {
      expect(
        pushRouteFromData({'type': 'message', 'chat_type': 'dm', 'chat_id': 'c2'}),
        '/chat/dm/c2',
      );
    });

    test('tawaran (nilai berupa String dari FCM) membuka chat market', () {
      expect(
        pushRouteFromData({'type': 'market_offer', 'chat_id': 'c3', 'price': '50000'}),
        '/chat/market/c3',
      );
    });

    test('komentar membuka postingan', () {
      expect(
        pushRouteFromData({'type': 'comment', 'post_id': 'p9'}),
        '/home/post/p9',
      );
    });

    test('tanpa type atau tanpa tujuan = null', () {
      expect(pushRouteFromData({}), isNull);
      expect(pushRouteFromData({'type': 'moderation'}), isNull);
    });
  });
}
