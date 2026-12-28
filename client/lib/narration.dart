import 'dart:async';
import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'game.dart';

String reviewSummary(Json game) {
  final index = game['key'] as int;
  final move = game['line'][index];
  final phase = move['phase'] as int;
  final actual = move['text'], better = move['better'];
  final advice = actual == better
      ? '这手与参考走法一致。'
      : '${move['loss'] >= 100 ? '这手有失子风险。' : ''}可以试试$better。';
  const tips = [
    '看看哪辆车还没出动，再检查中兵有没有保护。',
    '先找对方的将军、吃子和捉双，再决定如何进攻。',
    '先数清对方将帅的退路，再考虑怎样用车马兵封住出口。',
  ];
  return '第${index ~/ 2 + 1}回合，红方，全局第${index + 1}手，${stages[phase]}。红方实战走了$actual。$advice${tips[phase]}';
}

String spokenChess(String text) => text
    .replaceAll(RegExp('[车車]'), '居')
    .replaceAll('将军', '江军')
    .replaceAll(RegExp('[将將]帅'), '降帅')
    .replaceAll(RegExp(r'[*#`]+'), '');

Iterable<String> speechSegments(String text) sync* {
  final buffer = StringBuffer();
  // Keep all four characters of a move in one request for the local cache.
  const piece = '[车車居马馬炮砲兵卒帅帥将將仕士相象]';
  const digit = '[一二三四五六七八九1-9１-９]';
  final tokens = RegExp(
    '(?:$piece$digit|(?:[前中后後]|$digit)$piece)[进進退平]$digit|.',
    unicode: true,
    dotAll: true,
  );
  for (final match in tokens.allMatches(text)) {
    final char = match[0]!;
    buffer.write(char);
    if (buffer.length >= 100 ||
        (buffer.length >= 24 && '。！？；\n'.contains(char))) {
      final part = buffer.toString().trim();
      if (part.isNotEmpty) yield part;
      buffer.clear();
    }
  }
  final last = buffer.toString().trim();
  if (last.isNotEmpty) yield last;
}

class ReviewNarration extends StatefulWidget {
  const ReviewNarration(this.game, {super.key});
  final Json game;

  @override
  State<ReviewNarration> createState() => _ReviewNarrationState();
}

class _ReviewNarrationState extends State<ReviewNarration> {
  FlutterTts? engine;
  AudioPlayer? player;
  http.Client? client;
  Completer<void>? playback;
  String driver = '';
  String? playing;
  bool failed = false;
  int generation = 0;

  void finish(int id, {bool error = false}) {
    if (!mounted || generation != id) return;
    setState(() {
      playing = null;
      failed = error;
    });
  }

  Future<void> read(String label, String text) async {
    final id = ++generation;
    setState(() {
      playing = label;
      failed = false;
      driver = '';
    });
    final local = kIsWeb
        ? ['localhost', '127.0.0.1'].contains(Uri.base.host)
        : defaultTargetPlatform == TargetPlatform.windows;
    if (local) {
      final connection = client = http.Client();
      final remaining = speechSegments(spokenChess(text)).toList();
      try {
        while (remaining.isNotEmpty && id == generation) {
          setState(() => driver = 'CosyVoice · 正在合成');
          final response = await connection
              .post(
                Uri.parse('http://127.0.0.1:9880/tts'),
                headers: {'Content-Type': 'application/json', 'X-Yijie': '1'},
                body: utf8.encode(jsonEncode({'text': remaining.first})),
              )
              .timeout(const Duration(seconds: 90));
          if (id != generation) return;
          if (response.statusCode != 200 ||
              response.headers['content-type'] != 'audio/wav') {
            throw StateError('CosyVoice unavailable');
          }
          final audio = player ??= AudioPlayer();
          final done = playback = Completer<void>();
          final subscription = audio.onPlayerComplete.listen((_) {
            if (!done.isCompleted) done.complete();
          });
          try {
            setState(() => driver = 'CosyVoice · 本机播放');
            await audio.play(
              BytesSource(response.bodyBytes, mimeType: 'audio/wav'),
            );
            await done.future.timeout(const Duration(minutes: 3));
          } finally {
            await subscription.cancel();
          }
          remaining.removeAt(0);
        }
        finish(id);
        return;
      } catch (_) {
        if (id != generation) return;
        text = remaining.join();
        try {
          await player?.stop();
        } catch (_) {
          // The system reader can still work without an audio player.
        }
      } finally {
        connection.close();
        if (client == connection) client = null;
      }
    }
    if (id != generation) return;
    setState(() => driver = '系统语音');
    try {
      final voice = engine ??= FlutterTts();
      voice.setCompletionHandler(() => finish(id));
      voice.setErrorHandler((_) => finish(id, error: true));
      final language = await voice.setLanguage('zh-CN');
      if (id != generation) return;
      if (language == 0 || language == false) {
        finish(id, error: true);
        return;
      }
      final result = await voice.speak(spokenChess(text));
      if (result == 0 || result == false) finish(id, error: true);
    } catch (_) {
      finish(id, error: true);
    }
  }

  Future<void> stop() async {
    final id = ++generation;
    client?.close();
    if (playback?.isCompleted == false) playback!.complete();
    try {
      await player?.stop();
      await engine?.stop();
      finish(id);
    } catch (_) {
      finish(id, error: true);
    }
  }

  @override
  void dispose() {
    generation++;
    client?.close();
    if (playback?.isCompleted == false) playback!.complete();
    player?.dispose();
    if (playing != null && driver == '系统语音') engine?.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final summary = reviewSummary(widget.game);
    final report = widget.game['report'] as String?;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(summary),
        if (playing != null && driver.isNotEmpty) Text(driver),
        Wrap(
          children: [
            if (playing != null)
              TextButton.icon(
                onPressed: stop,
                icon: const Icon(Icons.stop_circle_outlined),
                label: Text('停止朗读 · $playing'),
              )
            else
              for (final (label, text) in [
                ('关键步', summary),
                if (report != null && report.trim().isNotEmpty)
                  ('AI 报告', report),
              ])
                TextButton.icon(
                  onPressed: () => read(label, text),
                  icon: const Icon(Icons.volume_up_outlined),
                  label: Text('朗读$label'),
                ),
          ],
        ),
        if (failed) const Text('无法朗读，请检查系统或浏览器是否支持中文语音。'),
      ],
    );
  }
}
