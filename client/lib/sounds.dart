import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

bool musicEnabled = true;
AudioPlayer? _menu;
bool _menuReady = false;
Future<void> menuClick() async {
  try {
    final player = _menu ??= AudioPlayer();
    if (!_menuReady) {
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setVolume(.55);
      await player.setSource(AssetSource('menu.wav'));
      _menuReady = true;
    } else {
      await player.seek(Duration.zero);
    }
    await player.resume();
  } catch (e) {
    debugPrint('菜单音效不可用 $e');
  }
}

VoidCallback menuAction(VoidCallback action) => () {
  menuClick();
  action();
};

final menuMusicEnabled = ValueNotifier(true);
final _cooldown = Stopwatch();
AudioPlayer? _focus, _lift;
bool _focusReady = false, _liftReady = false;
void menuFocus(bool active) {
  if (!active || (_cooldown.isRunning && _cooldown.elapsedMilliseconds < 100)) {
    return;
  }
  _cooldown
    ..reset()
    ..start();
  _effect(true);
}

Future<void> _effect(bool focus) async {
  try {
    final player = focus
        ? (_focus ??= AudioPlayer())
        : (_lift ??= AudioPlayer());
    final ready = focus ? _focusReady : _liftReady;
    if (!ready) {
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setVolume(focus ? 0.24 : .66);
      await player.setSource(AssetSource(focus ? 'focus.wav' : 'lift.wav'));
      if (focus) {
        _focusReady = true;
      } else {
        _liftReady = true;
      }
    } else {
      await player.seek(Duration.zero);
    }
    await player.resume();
  } catch (e) {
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
