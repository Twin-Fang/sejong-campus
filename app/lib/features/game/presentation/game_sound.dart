import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/line_icon.dart';
import '../../../core/widgets/notice_toast.dart';
import '../domain/entities/game.dart';
import 'game_labels.dart';

const _channel = MethodChannel('sejongcampus/device');

// 웹의 sound.ts와 같은 높이, 길이, 크기로 만든 소리다
String _assetOf(GameType game) => 'assets/sounds/${game.name}.wav';

final gameSoundProvider = NotifierProvider<GameSoundNotifier, bool>(GameSoundNotifier.new);

/// 게임의 소리를 켰는지. 웹처럼 앱을 켤 때마다 꺼진 채로 시작한다. 휴대폰이 무음이면 켜도 나지 않는다.
class GameSoundNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  Future<void> toggle() async {
    if (!state) await _channel.invokeMethod<void>('loadSounds', [for (final game in GameType.values) _assetOf(game)]);
    state = !state;
  }

  void play(GameType game) {
    if (state) unawaited(_channel.invokeMethod<void>('playSound', _assetOf(game)));
  }
}

/// 머리줄의 소리 버튼.
class GameSoundButton extends ConsumerWidget {
  const GameSoundButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOn = ref.watch(gameSoundProvider);
    return IconButton(
      tooltip: isOn ? '소리 끄기' : '소리 켜기',
      onPressed: () async {
        try {
          await ref.read(gameSoundProvider.notifier).toggle();
        } on PlatformException {
          if (context.mounted) showErrorNotice(context, '소리를 켜지 못했어요. 잠시 뒤 다시 시도해 주세요.');
        }
      },
      icon: LineIcon(isOn ? soundOnPath : soundOffPath),
    );
  }
}
