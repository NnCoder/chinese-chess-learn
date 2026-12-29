import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

bool musicEnabled = true;
bool _audioBroken = false;
Future<void> menuClick() async {}

VoidCallback menuAction(VoidCallback action) => action;

final menuMusicEnabled = ValueNotifier(true);
AudioPlayer? _lift;
bool _liftReady = false;
void menuFocus(bool active) {}

Future<void> _effect(bool focus) async {
  if (_audioBroken || focus) return;
  try {
    final player = _lift ??= AudioPlayer();
    if (!_liftReady) {
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setVolume(.66);
      await player.setSource(AssetSource('lift.wav'));
      _liftReady = true;
    } else {
      await player.seek(Duration.zero);
    }
    await player.resume();
  } catch (e) {
    if (e.toString().contains('MissingPluginException')) _audioBroken = true;
    debugPrint('音效播放失败 $e');
  }
}

void liftPiece() => _effect(false);

class BackgroundMusic {
  AudioPlayer? _player;
  double _level = 0;
  Future<void> _queue = Future.value();
  void setLevel(double value) {
    if (_level == value) return;
    _level = value;
    _queue = _queue.then((_) => _sync());
  }

  Future<void> _sync() async {
    if (_audioBroken) return;
    try {
      final current = _player;
      if (_level == 0) {
        _player = null;
        await current?.dispose();
      } else if (current != null) {
        await current.setVolume(_level);
      } else {
        final p = _player = AudioPlayer();
        await p.setReleaseMode(ReleaseMode.loop);
        if (_level > 0) {
          await p.play(AssetSource('eastern.mp3'), volume: _level);
        }
      }
    } catch (e) {
      debugPrint('背景音乐不可用 $e');
      final failed = _player;
      _player = null;
      _level = 0;
      await failed?.dispose().catchError((Object e) {
        debugPrint('$e');
      });
    }
  }
}

Future<void> saveMenuMusic(bool value) async {
  menuMusicEnabled.value = value;
  await (await SharedPreferences.getInstance()).setBool('menuMusic', value);
}

Future<void> saveMusic(bool value) async {
  musicEnabled = value;
  await (await SharedPreferences.getInstance()).setBool('matchMusic', value);
}
