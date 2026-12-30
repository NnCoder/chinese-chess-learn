import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'chess.dart';

class DeepSeek {
  static const model = 'deepseek-flash';
  static const _name = 'yijie.deepseek.key';
  static const _store = FlutterSecureStorage();
  static String _key = '';
  static bool get configured => _key.isNotEmpty;
  static bool storageError = false;

  static Future<void> restore() async {
    if (kIsWeb) return;
    try {
      _key = await _store.read(key: _name) ?? '';
    } catch (_) {
      storageError = true;
    }
  }

  static Future<void> save(String value) async {
    if (!kIsWeb) {
      if (value.isEmpty) {
        await _store.delete(key: _name);
      } else {
        await _store.write(key: _name, value: value);
      }
    }
    storageError = false;
    _key = value;
  }

  static Future<Map<String, dynamic>> _request(
    String key, {
    Map<String, dynamic>? body,
  }) async {
    final check = body == null;
    final request =
        http.Request(
            check ? 'GET' : 'POST',
            Uri.https(
              'api.deepseek.com',
              check ? '/models' : '/chat/completions',
            ),
          )
          ..followRedirects = false
          ..headers['Authorization'] = 'Bearer $key';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.bodyBytes = utf8.encode(jsonEncode(body));
    }
    final client = http.Client();
    try {
      final res = await client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(
            Duration(
              seconds: check
                  ? 10
                  : body['max_tokens'] == 128
                  ? 15
                  : 45,
            ),
          );
      if (res.statusCode != 200) {
        throw DeepSeekError(switch (res.statusCode) {
          401 || 403 => '密钥未通过验证，请检查后重新输入。',
          402 => 'DeepSeek 账户余额不足。',
          429 => '请求较多，请稍后再试。',
          _ => 'DeepSeek 暂时不可用，请稍后再试。',
        });
      }
      return jsonDecode(utf8.decode(res.bodyBytes));
    } finally {
      client.close();
    }
  }

  static Future<void> verify(String value) async {
    final res = await _request(value.isEmpty ? _key : value);
    if (res['data'] is! List) throw const DeepSeekError('无法确认密钥状态。');
  }

  static Future<Map<String, dynamic>> ask(Map<String, dynamic> input) async {
    final key = _key;
    final move = input['kind'] == 'move';
    final verified = input['verified'] as Map?;
    final line = input['line'] as List;
    final level = input['level'] as int;
    Board board = initial, focus = initial;
    final record = <String>[];
    final positions = <Board>[];
    for (int i = 0; i < line.length; i++) {
      final m = decodeMove(line[i]);
      if (verified != null) positions.add(board);
      if (i == input['key']) focus = board;
      record.add(notation(board, m));
      board = play(board, m);
    }
    if (move) focus = board;
    final data = <String, dynamic>{
      '红先黑后': record,
      '难度': ['轻松', '简单', '标准', '困难', '挑战'][level],
      '局面从黑方底线到红方底线': [
        for (int y = 0; y < 10; y++)
          focus
              .skip(y * 9)
              .take(9)
              .map((p) => p == 0 ? '·' : '${p > 0 ? "红" : "黑"}${glyph(p)}')
              .join(' '),
      ],
    };
    final pool = <Move>[];
    if (move) {
      final preferred = input['preferred'];
      if (preferred != null) {
        pool.add(decodeMove(preferred));
      } else {
        pool.addAll(await compute(_options, (board, level)));
      }
      data['候选'] = [
        for (final (id, m) in pool.indexed)
          {'id': id, '走法': notation(board, m)},
      ];
    } else {
      final i = input['key'] as int;
      data.addAll({
        '结果': input['result'],
        '关键手数': i + 1,
        '图示关键回合': i ~/ 2 + 1,
        '红方实战': record[i],
        '引擎参考': notation(
          focus,
          input['preferred'] == null
              ? (await compute(evaluate, focus)).first.move
              : decodeMove(input['preferred']),
        ),
      });
    }
    if (verified != null) {
      List<String> variation(Board b, List moves) {
        final result = <String>[];
        for (final raw in moves) {
          final m = decodeMove(raw);
          result.add(notation(b, m));
          b = play(b, m);
        }
        return result;
      }

      final losses = verified['losses'] as List;
      data['Pikafish红方逐回合分差'] = losses;
      data['六维分（开局、中局、残局、精准、稳定、失误后回稳，null表示样本不足）'] = verified['radar'];
      data['重点回合'] = [
        for (final p in verified['points'] as List)
          {
            '回合': p['index'] ~/ 2 + 1,
            '实战': record[p['index']],
            '分差': losses[p['index'] ~/ 2],
            '推荐变化': variation(positions[p['index']], p['pv']),
            '实战后可能应对': variation(
              play(positions[p['index']], decodeMove(line[p['index']])),
              p['reply'],
            ),
          },
      ];
    }
    if (key != _key) throw const DeepSeekError('密钥已经变更。');
    final answer = await _request(
      key,
      body: {
        'model': model,
        'stream': false,
        'thinking': {'type': 'disabled'},
        'max_tokens': move ? 128 : 1200,
        if (move) 'response_format': {'type': 'json_object'},
        'messages': [
          {
            'role': 'system',
            'content': verified != null
                ? '你是中国象棋教练，用简体中文纯文本分三段写约350字，面向红方。第一段「棋局点评」结合实际阶段与分差概括优点和薄弱环节。第二段「关键失误」逐项注明回合、实战、估算分差和推荐，比较实战后对方可选应对与推荐变化，说明具体原因。分差达到100才算失误，超过250为大漏，无失误时改讲值得保留的好习惯。第三段「训练建议」针对上述问题给两项练习，写明起始回合、练习步骤、次数和验收目标。严格区分实战与Pikafish推演，不编造走法、杀法或胜负，练习表示未判胜负。'
                : move
                ? '你执黑陪练中国象棋。按难度从候选中选一步，初学者优先平稳出子。结合红方刚走的一步，用一句不超过26字的中文指导红方。入门讲保护和出子，高手讲次序和攻守。称红方为你，不报回合，不虚构威胁，不直接给出下一步。只输出 JSON {"id":整数,"comment":"点评"}。'
                : '用中文给红方写约200字复盘。根据棋谱和图示分析具体关键步、得失和改进方法，推荐适合的棋谱或杀法练习。不要虚构实战。红黑各走一手为一回合，红方为奇数手，黑方为偶数手。末尾另起一行严格按格式写「演示第N手：走法 走法｜具体理由」，N用从1起的全局手数，走法从该手之前局面开始，第一步采用引擎参考，最多4手。再另起一行写「学谱：走法 走法」，从标准初始局面红先推荐相关合法开局，只写中文记谱，空格分隔。',
          },
          {'role': 'user', 'content': jsonEncode(data)},
        ],
      },
    );
    final content = (answer['choices'][0]['message']['content'] as String)
        .trim();
    if (content.isEmpty) throw const DeepSeekError('没有收到模型回复。');
    if (!move) return {'model': model, 'text': content};
    final parsed = jsonDecode(content);
    final id = parsed['id'];
    if (id is! int || id < 0 || id >= pool.length) {
      throw const DeepSeekError('模型未选出合法着法。');
    }
    return {
      'model': model,
      'move': encodeMove(pool[id]),
      if (parsed['comment'] is String) 'comment': parsed['comment'],
    };
  }
}

List<Move> _options((Board, int) input) {
  final (b, l) = input;
  final moves = candidateMoves(b, -1, l).map((a) => a.move).toList();
  final quiet = moves.where((m) => b[m.$2] == 0);
  return (l < 2 && quiet.length >= 3 ? quiet : moves).take(16).toList();
}

class DeepSeekError implements Exception {
  const DeepSeekError(this.message);
  final String message;
}
