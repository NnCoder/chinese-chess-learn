import 'package:flutter_test/flutter_test.dart';
import 'package:yijie/strength_report.dart';

void main() {
  test('真实服务复核', () async {
    final line = [
      for (final m in [[70,67],[7,24],[82,65],[1,20],[56,47],[33,42],[88,69]])
        {'m': m},
    ];
    expect(await verifyGame(line, (_) => true), hasLength(4));
  }, skip: !const bool.fromEnvironment('LIVE_ENGINE'));
}
