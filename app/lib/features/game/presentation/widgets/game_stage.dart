import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../../../core/theme/app_motion.dart';
import '../../domain/entities/game.dart';
import '../providers/game_room_provider.dart' show GameMotion;
import 'game_confetti.dart';
import 'ladder_board.dart';
import 'lunch_reel.dart';
import 'wheel_board.dart';

const _maxWidth = 480.0;

/// 돌기 전에 보일 것. 고른 것이 바뀌면 함께 바뀐다.
typedef GameIdle = ({List<Food> foods, List<String> names, List<WheelItem> items});

/// 게임 판. [motion]이 있으면 정해진 [result]까지 움직이고 다 움직이면 [onDone]을 부른다. 결과를 보일 뿐 정하지 않는다.
/// 결과는 아래에 글로 있어 화면 낭독기는 판을 읽지 않는다.
class GameStage extends StatefulWidget {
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
  State<GameStage> createState() => _GameStageState();
}

class _GameStageState extends State<GameStage> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((_) => _tick());

  /// 움직이기 시작한 뒤로 지난 시간. 멈춰 있으면 끝 시간이다.
  late final _elapsed = ValueNotifier(widget.game.spinning);
  Timer? _done;
  int _celebrations = 0;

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
    if (widget.motion != null) _elapsed.value = _passed;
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
