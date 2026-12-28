import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yijie/deepseek.dart';
import 'package:yijie/game.dart';
import 'package:yijie/main.dart';
import 'package:yijie/chess.dart';

void main() {
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    await DeepSeek.restore();
  });
  testWidgets('缺密钥引导、保存后继续、清除', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final game = Game(
      await SharedPreferences.getInstance(),
      jsonDecode(File('courses.json').readAsStringSync()),
    );
    await t.pumpWidget(Yijie(game));
    Future<void> press(String s) async {
      await t.ensureVisible(find.text(s));
      await t.pumpAndSettle();
      await t.tap(find.text(s));
      await t.pumpAndSettle();
    }

    await http.runWithClient(
      () async {
        await press('AI 对练');
        expect(find.text('先用本地陪练'), findsOneWidget);
        await press('去设置');
        await press('菜单背景音乐');
        expect(game.prefs.getBool('menuMusic'), isFalse);
        await press('菜单背景音乐');
        expect(game.prefs.getBool('menuMusic'), isTrue);
        await press('对弈背景音乐');
        expect(game.prefs.getBool('matchMusic'), isFalse);
        await press('对弈背景音乐');
        expect(game.prefs.getBool('matchMusic'), isTrue);
        expect(t.widget<TextField>(find.byType(TextField)).obscureText, isTrue);
        await t.enterText(find.byType(TextField), 'test-sample');
        await press('保存密钥');
        expect(DeepSeek.configured, true);
        await press('确认');
        expect(game.mode, 1);
        expect(game.prefs.getString(storeKey), isNot(contains('test-sample')));
        await press('结束对弈');
        await t.tap(find.byTooltip('设置'));
        await t.pumpAndSettle();
        await press('清除密钥');
        await press('确认清除');
        expect(DeepSeek.configured, false);
        expect(game.mode, 0);
      },
      () => MockClient((req) async => http.Response('{"enabled":false}', 200)),
    );
  });
  test('个人密钥仅发送至官方域名，选招与复盘使用模拟响应', () async {
    await DeepSeek.save('test-sample');
    await http.runWithClient(
      () async {
        await DeepSeek.verify('');
        final input = {
          'kind': 'move',
          'level': 1,
          'line': [
            [70, 67],
          ],
        };
        final answer = await DeepSeek.ask(input);
        expect(answer['comment'], 'Good');
        expect(
          legal(play(initial, (70, 67)), -1),
          contains(decodeMove(answer['move'])),
        );
        final report = await DeepSeek.ask({
          ...input,
          'kind': 'review',
          'key': 0,
          'result': '练习',
        });
        expect(report['text'], 'review');
      },
      () => MockClient((req) async {
        expect(req.url.host, 'api.deepseek.com');
        expect(req.headers['Authorization'], 'Bearer test-sample');
        if (req.url.path == '/models') return http.Response('{"data":[]}', 200);
        final move = jsonDecode(req.body)['max_tokens'] == 128;
        return http.Response(
          jsonEncode({
            'choices': [
              {
                'message': {
                  'content': move ? '{"id":0,"comment":"Good"}' : 'review',
                },
              },
            ],
          }),
          200,
        );
      }),
    );
  });
}
