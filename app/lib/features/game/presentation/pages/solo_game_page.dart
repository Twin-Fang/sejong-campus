import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/links/open_link.dart' show openInvited;
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../auth/presentation/ask_login.dart';
import '../../domain/entities/game.dart';
import '../../domain/game_rules.dart';
import '../../game_providers.dart';
import '../game_labels.dart';
import '../game_sound.dart';
import '../providers/game_room_provider.dart' show GameMotion;
import '../save_result.dart';
import '../widgets/game_parts.dart';
import '../widgets/game_sheet.dart';
import '../widgets/game_stage.dart';
import '../widgets/list_editors.dart';
import '../widgets/lunch_editor.dart';

/// 혼자 하는 게임. 적은 것과 결과를 서버에 보내지 않는다.
class SoloGamePage extends ConsumerStatefulWidget {
  const SoloGamePage({super.key, required this.game});

  final GameType game;

  @override
  ConsumerState<SoloGamePage> createState() => _SoloGamePageState();
}

class _SoloGamePageState extends ConsumerState<SoloGamePage> {
  GameResult? _result;
  GameMotion? _motion;
  bool _preparing = false;

  /// 숨기거나 더한 음식과 쉬는 게임을 앱에 돌아올 때 다시 받는다.
  late final _lifecycle = AppLifecycleListener(
    onShow: () {
      ref.invalidate(restingGamesProvider);
      if (_game == GameType.lunch) ref.invalidate(gameFoodsProvider);
    },
  );

  GameType get _game => widget.game;

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final setup = ref.read(soloSetupProvider);
    final GameResult result;
    if (_game == GameType.lunch) {
      setState(() => _preparing = true);
      final foods = await _latestFoods(setup.lunch);
      if (!mounted) return;
      setState(() => _preparing = false);
      if (foods.length < minChoices) return showErrorNotice(context, '고를 음식을 두 가지 이상 남겨 주세요.');
      result = dealLunch(foods);
    } else {
      result = _game == GameType.wheel
          ? dealWheel([for (final item in setup.items) (name: item.name.trim(), weight: item.weight)])
          : dealLadder(
              [for (final name in setup.names) name.trim()],
              [for (final outcome in setup.outcomes) outcome.trim()],
            );
    }
    final watch = Stopwatch()..start();
    setState(() {
      _result = result;
      _motion = GameMotion(() => watch.elapsed);
    });
  }

  /// 숨긴 음식이 나오지 않게 지금의 목록에서 고른다. 받지 못하면 보던 것에서 고른다.
  Future<List<Food>> _latestFoods(LunchSetup lunch) async {
    final provider = gameFoodsProvider(lunch.cafeteria);
    final shown = ref.read(provider).value ?? const [];
    try {
      return candidatesOf(await ref.refresh(provider.future), lunch);
    } catch (_) {
      return candidatesOf(shown, lunch);
    }
  }

  Future<void> _edit() => showAppBottomSheet<void>(
    context,
    builder: (_) => Consumer(
      builder: (context, ref, _) {
        final setup = ref.watch(soloSetupProvider), notifier = ref.read(soloSetupProvider.notifier);
        final isWheel = _game == GameType.wheel;
        return GameSheet(
          title: isWheel ? '무엇을 돌릴까요?' : '누가 탈까요?',
          footer: [AppButton(label: '다 고쳤어요', onPressed: _isWritten(setup) ? () => Navigator.pop(context) : null)],
          children: [
            if (isWheel)
              WheelEditor(
                items: setup.items,
                onChanged: (items) => notifier.change(items: items),
              )
            else
              LadderEditor(
                names: setup.names,
                outcomes: setup.outcomes,
                onChanged: (names, outcomes) => notifier.change(names: names, outcomes: outcomes),
              ),
          ],
        );
      },
    ),
  );

  bool _isWritten(SoloSetup setup) => isUsable(
    _game == GameType.wheel ? [for (final item in setup.items) item.name] : [...setup.names, ...setup.outcomes],
  );

  @override
  Widget build(BuildContext context) {
    // 고른 것이 바뀌면 앞의 결과를 치운다
    ref.listen(soloSetupProvider, (_, _) {
      setState(() {
        _result = null;
        _motion = null;
      });
    });
    if (ref.watch(restingGamesProvider).value?.contains(_game) ?? false) return _Resting(_game);
    final setup = ref.watch(soloSetupProvider);
    final groups = _game == GameType.lunch ? ref.watch(gameFoodsProvider(setup.lunch.cafeteria)).value : null;
    final foods = candidatesOf(groups ?? const [], setup.lunch);
    final isReady = _game == GameType.lunch ? foods.length >= minChoices : _isWritten(setup);
    final result = _motion == null ? _result : null;
    final isBusy = _preparing || _motion != null;
    return BackScaffold(
      title: _game.label,
      actions: const [GameSoundButton()],
      body: GameLayout(
        footer: [
          AppButton(
            label: isBusy ? '고르고 있어요' : (_result == null ? _game.run : _game.again),
            onPressed: isReady && !isBusy ? _run : null,
          ),
        ],
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
            child: GameStage(
              game: _game,
              result: _result,
              idle: (
                foods: foods,
                names: [for (final (i, name) in setup.names.indexed) name.trim().isEmpty ? '${i + 1}번째' : name],
                items: setup.items,
              ),
              motion: _motion,
              onDone: () => setState(() => _motion = null),
            ),
          ),
          ResultView(game: _game, result: result),
          if (_game == GameType.lunch)
            LunchEditor(
              lunch: setup.lunch,
              onChanged: (lunch) => ref.read(soloSetupProvider.notifier).change(lunch: lunch),
            )
          else
            GameRow(
              icon: _game == GameType.wheel ? listPath : peoplePath,
              label: _game == GameType.wheel ? '항목 고치기' : '사람과 결과 고치기',
              detail: _game == GameType.wheel
                  ? [for (final item in setup.items) item.name].join(', ')
                  : '${setup.names.length}명 · ${{...setup.outcomes}.join(', ')}',
              onTap: _edit,
            ),
          if (result != null)
            GameRow(icon: savePath, label: '결과를 이미지로 저장하기', onTap: () => saveResult(context, _game, result)),
          GameRow(
            icon: peoplePath,
            label: '같이 하기',
            detail: '친구를 불러 모두의 화면에서 함께 봐요',
            onTap: () => pushAfterLogin(context, ref, createPath(game: _game)),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, 0),
            child: GameHint('여기서 나온 결과는 서버에 남지 않아요.'),
          ),
        ],
      ),
    );
  }
}

/// 꺼 둔 게임을 열었을 때.
class _Resting extends StatelessWidget {
  const _Resting(this.game);

  final GameType game;

  @override
  Widget build(BuildContext context) => BackScaffold(
    title: '미니게임',
    body: MessageView(
      scene: SolidScene.gone,
      title: '${withTopic(game.label)} 잠시 쉬고 있어요',
      message: '다시 열리면 할 수 있어요. 다른 게임을 해 보세요.',
      actionLabel: '다른 게임 하러 가기',
      onAction: () => openInvited(context, gamesPath),
    ),
  );
}
