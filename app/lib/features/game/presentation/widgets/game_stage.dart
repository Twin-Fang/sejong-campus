import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_motion.dart';
import '../../domain/entities/game.dart';
import '../game_sound.dart';
import '../providers/game_room_provider.dart' show GameMotion;
import 'game_confetti.dart';
import 'ladder_board.dart';
import 'lunch_reel.dart';
import 'wheel_board.dart';

const _maxWidth = 480.0;

/// 화면이 이보다 오래 멈췄다 움직이면 지나간 소리를 늦게 내지 않는다.
const _soundGap = Duration(milliseconds: 200);

/// 돌기 전에 보일 것. 고른 것이 바뀌면 함께 바뀐다.
typedef GameIdle = ({List<Food> foods, List<String> names, List<WheelItem> items});

/// 게임 판. [motion]이 있으면 정해진 [result]까지 움직이고 다 움직이면 [onDone]을 부른다. 결과를 보일 뿐 정하지 않는다.
/// 결과는 아래에 글로 있어 화면 낭독기는 판을 읽지 않는다.
class GameStage extends ConsumerStatefulWidget {
  const GameStage({
    super.key,
    required this.game,
    required this.result,
    required this.idle,
    required this.motion,
    required this.onDone,
  });

  final GameType game;
  final GameResult? result;
  final GameIdle idle;
  final GameMotion? motion;
  final VoidCallback onDone;

  @override
  ConsumerState<GameStage> createState() => _GameStageState();
}

class _GameStageState extends ConsumerState<GameStage> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((_) => _tick());

  /// 움직이기 시작한 뒤로 지난 시간. 멈춰 있으면 끝 시간이다.
  late final _elapsed = ValueNotifier(widget.game.spinning);
  Timer? _done;
  int _celebrations = 0;

  /// 앞서 그린 때와 그때의 자리. 자리가 바뀌면 소리를 낸다.
  ({Duration elapsed, int step})? _before;

  @override
  void initState() {
    super.initState();
    if (widget.motion != null) _start();
  }

  @override
  void didUpdateWidget(GameStage old) {
    super.didUpdateWidget(old);
    if (widget.motion != old.motion) widget.motion == null ? _rest() : _start();
  }

  @override
  void dispose() {
    _done?.cancel();
    _ticker.dispose();
    _elapsed.dispose();
    super.dispose();
  }

  void _start() {
    _done?.cancel();
    _before = null;
    final motion = widget.motion!;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.motion != motion) return;
      // 아래를 보던 화면에서도 도는 것이 보이게 한다
      final duration = AppMotion.of(context, AppMotion.normal);
      Scrollable.ensureVisible(
        context,
        duration: duration,
        curve: AppMotion.standard,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      );
      if (duration == Duration.zero) {
        _rest();
        widget.onDone();
        return;
      }
      _done = Timer(widget.game.spinning - _passed, _finish);
      if (!_ticker.isActive) _ticker.start();
    });
    _elapsed.value = _passed;
  }

  void _finish() {
    _rest();
    setState(() => _celebrations++);
    widget.onDone();
  }

  void _rest() {
    _done?.cancel();
    _ticker.stop();
    _elapsed.value = widget.game.spinning;
  }

  Duration get _passed {
    final elapsed = widget.motion!.elapsed(), most = widget.game.spinning;
    return elapsed < Duration.zero ? Duration.zero : (elapsed > most ? most : elapsed);
  }

  void _tick() {
    if (widget.motion == null) return;
    _elapsed.value = _passed;
    _sound(_elapsed.value);
  }

  /// 웹의 Stage.tsx와 같은 때에 소리를 낸다.
  void _sound(Duration elapsed) {
    final step = switch (widget.result) {
      final LunchResult result => reelCellAt(result, elapsed),
      final WheelResult result => wheelSliceAt(result, elapsed),
      LadderResult() => elapsed < ladderTravel ? 0 : 1,
      null => null,
    };
    if (step == null) return;
    final before = _before;
    _before = (elapsed: elapsed, step: step);
    if (before == null || before.step == step || elapsed - before.elapsed > _soundGap) return;
    ref.read(gameSoundProvider.notifier).play(widget.game);
  }

  @override
  Widget build(BuildContext context) {
    final GameStage(:game, :result, :idle, :motion) = widget;
    return ExcludeSemantics(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxWidth),
          child: GameConfetti(
            count: _celebrations,
            child: switch (game) {
              GameType.lunch => LunchReel(
                result: result is LunchResult ? result : null,
                foods: idle.foods,
                elapsed: _elapsed,
              ),
              GameType.ladder => LadderBoard(
                result: result is LadderResult ? result : null,
                names: idle.names,
                elapsed: _elapsed,
                isMoving: motion != null,
              ),
              GameType.wheel => WheelBoard(
                result: result is WheelResult ? result : null,
                items: idle.items,
                elapsed: _elapsed,
              ),
            },
          ),
        ),
      ),
    );
  }
}

/// 전체 [duration] 가운데 지난 비율(0~1).
double portionOf(Duration elapsed, Duration duration) =>
    (elapsed.inMicroseconds / duration.inMicroseconds).clamp(0.0, 1.0);
