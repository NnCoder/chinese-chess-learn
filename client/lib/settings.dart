import 'package:shared_preferences/shared_preferences.dart';
import 'theatre.dart';
import 'sounds.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'board.dart' show kChessFont, kChessFontFallback;
import 'deepseek.dart';

class CoachSettings extends StatefulWidget {
  const CoachSettings({super.key});
  @override
  State<CoachSettings> createState() => _CoachSettingsState();
}

class _CoachSettingsState extends State<CoachSettings> {
  bool speak = true;
  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      if (mounted) setState(() => speak = prefs.getBool('coachVoice') ?? true);
    });
  }

  final field = TextEditingController();
  bool hidden = true, working = false;
  String feedback = '';
  @override
  void dispose() {
    field.dispose();
    super.dispose();
  }

  Future<void> apply({bool check = false, bool clear = false}) async {
    final key = field.text.trim();
    if (!clear &&
        ((key.isEmpty && (!check || !DeepSeek.configured)) ||
            RegExp(r'\s').hasMatch(key))) {
      setState(() => feedback = '请输入完整的 API Key，密钥中不能有空格。');
      return;
    }
    if (clear) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (c) => ScrollDialog(
          title: const Text('清除本机密钥？'),
          content: const Text('清除后仍可使用本地陪练。已保存的棋谱和复盘会保留。'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('确认清除'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
    }
    setState(() {
      working = true;
      feedback = '';
    });
    try {
      if (check) {
        await DeepSeek.verify(key);
        feedback = key.isEmpty ? '已保存的密钥验证通过。' : '验证通过，点击保存即可使用。';
      } else {
        await DeepSeek.save(clear ? '' : key);
        if (mounted) Navigator.pop(context, !clear);
      }
    } on DeepSeekError catch (e) {
      feedback = e.message;
    } catch (_) {
      feedback = check ? '暂时连不上 DeepSeek，请检查网络后重试。' : '无法更新系统安全存储，请检查设备权限。';
    } finally {
      if (mounted) setState(() => working = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: walnut,
    appBar: const GameHeader('设置'),
    body: Stack(
      fit: StackFit.expand,
      children: [
        const Scene(),
        const ColoredBox(color: Colors.black38),
        SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 610),
                child: ScrollPaper(
                  Material(
                    color: const Color(0xfff5ead2),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: DefaultTextStyle(
                        style: const TextStyle(
                          color: walnut,
                          fontSize: 15,
                          height: 1.4,
                          fontFamily: kChessFont,
                          fontFamilyFallback: kChessFontFallback,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 12,
                          children: [
                            Text('声音设置', style: brush(24)),
                            SwitchListTile(
                              title: const Text('AI 对练语音指导'),
                              subtitle: const Text('关闭后仍显示文字点评'),
                              value: speak,
                              onChanged: (v) async {
                                setState(() => speak = v);
                                await (await SharedPreferences.getInstance())
                                    .setBool('coachVoice', v);
                              },
                            ),
                            SwitchListTile(
                              title: const Text('菜单背景音乐'),
                              value: menuMusicEnabled.value,
                              onChanged: (v) {
                                setState(() {
                                  saveMenuMusic(v);
                                });
                              },
                            ),
                            SwitchListTile(
                              title: const Text('对弈背景音乐'),
                              subtitle: const Text(
                                'Eastern Thought · Kevin MacLeod\nincompetech.com · CC BY 4.0',
                              ),
                              value: musicEnabled,
                              onChanged: (v) {
                                setState(() {
                                  saveMusic(v);
                                });
                              },
                            ),

                            const Divider(color: Color(0xffb69360)),
                            Text('DeepSeek 在线教练', style: brush(23)),
                            Text(
                              DeepSeek.configured
                                  ? '已配置个人密钥 · 输入新密钥可替换'
                                  : '未配置个人密钥 · 本地陪练可直接使用',
                            ),
                            if (DeepSeek.storageError)
                              const Text('暂时无法读取本机安全存储。'),
                            TextField(
                              controller: field,
                              enabled: !working,
                              obscureText: hidden,
                              autocorrect: false,
                              enableSuggestions: false,
                              onChanged: (_) {
                                if (feedback.isNotEmpty) {
                                  setState(() => feedback = '');
                                }
                              },
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: const Color(0xfffff9eb),
                                border: const OutlineInputBorder(),
                                labelText: 'DeepSeek API Key',
                                hintText: '粘贴你的 API Key',
                                suffixIcon: IconButton(
                                  tooltip: hidden ? '显示输入' : '隐藏输入',
                                  icon: Icon(
                                    hidden
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                  onPressed: () =>
                                      setState(() => hidden = !hidden),
                                ),
                              ),
                            ),
                            Text(
                              kIsWeb
                                  ? '密钥只在当前网页内存中使用，刷新或关闭后失效。请仅在可信页面输入。'
                                  : '密钥保存在这台设备的安全存储中，不写入棋谱。',
                            ),
                            const Text(
                              '个人密钥仅用于直连 DeepSeek 官方接口。验证只查询模型列表，在线对弈和复盘会发送棋谱，可能产生费用。',
                            ),
                            const SelectableText(
                              '密钥管理　https://platform.deepseek.com/api_keys',
                            ),
                            if (working) const LinearProgressIndicator(),
                            if (feedback.isNotEmpty) Text(feedback),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: WoodButton(
                                    kIsWeb ? '本次使用' : '保存密钥',
                                    working ? null : () => apply(),
                                    accent: true,
                                    width: 160,
                                    height: 48,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: WoodButton(
                                    '验证连接',
                                    working ? null : () => apply(check: true),
                                    width: 160,
                                    height: 48,
                                  ),
                                ),
                              ],
                            ),
                            if (DeepSeek.configured || DeepSeek.storageError)
                              TextButton(
                                onPressed: working
                                    ? null
                                    : () => apply(clear: true),
                                child: const Text('清除密钥'),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
