import 'package:flutter_test/flutter_test.dart';
import 'package:app/notifications/notifications_utils.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('parseNotificationPayload', () {
    test('works for chat messages', () async {
      final dateString = DateTime.now().toString();
      final data = {
        'id': "3",
        'otherId': "4",
        'nullField': "null",
        'text': "hello",
        'date': dateString
      };
      final res = parseNotificationPayload(data);
      expect(res['id'], 3);
      expect(res['otherId'], 4);
      expect(res['nullField'], null);
      expect(res['text'], "hello");
      expect(res['date'], dateString);
    });

    test('works for media', () async {
      final dateString = DateTime.now().toString();
      const versionsString = """[
        {'url': 'url1', 'id': 1, 'otherInt': '2', 'version': 'original'},
        {'url': 'url2', 'id': 5, 'otherInt': '6', 'version': 'small'}
        ]""";
      final data = {
        'id': "3",
        'otherId': "4",
        'booleanField1': "False",
        'booleanField2': "True",
        'date': dateString,
        'versions': versionsString
      };

      final res = parseNotificationPayload(data);
      expect(res['id'], 3);
      expect(res['otherId'], 4);
      expect(res['booleanField1'], false);
      expect(res['booleanField2'], true);
      expect(res['date'], dateString);
      expect(res['versions'][0]['url'], 'url1');
      expect(res['versions'][0]['id'], 1);
      expect(res['versions'][1]['otherInt'], 6);
      expect(res['versions'][1]['version'], 'small');
    });
  });
}
