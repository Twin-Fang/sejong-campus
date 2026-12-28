import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/widgets/line_icon.dart';
import '../feed_tone.dart';
import '../story_art.dart';
import '../story_ask.dart';
import '../story_ink.dart';

/// 이만큼 움직이기 전에는 누른 것으로 본다.
const _slop = 6.0;

/// 손가락으로 만지기 쉬운 가장 작은 크기.
const _minTouch = 44.0;

/// 휴지통의 가운데가 판의 아래에서 떨어진 거리와, 버려지는 거리.
const _bin = 39.5, _near = 46.0;

/// 끄는 중인 것. [isOver]면 휴지통 위에 있다.
typedef StoryDrag = ({String id, bool isOver});

/// 사진 판에서 얹은 것과 사진을 끌고, 두 손가락으로 키우고 돌린다. 끌어서 휴지통에 놓으면 지운다.
class StoryBoard extends StatefulWidget {
  const StoryBoard({
    super.key,
    required this.photo,
    required this.art,
    required this.shown,
    required this.onArt,
    required this.isStill,
    required this.isMovable,
    required this.onTap,
    required this.onDrag,
    this.draft,
    this.live,
  });

  final StoryPhoto? photo;
  final StoryArt art;

  /// 화면에 그릴 것. 휴지통 위에 있는 것이 작아지는 것만 [art]와 다르다.
  final StoryArt shown;
  final ValueChanged<StoryArt> onArt;

  /// 지금 고치는 것.
  final StoryItem? draft;

  /// 그리는 중인 획.
  final Stroke? live;

  /// 다른 도구를 쓰는 중이라 얹은 것을 만지지 않는다.
  final bool isStill;

  /// 사진을 손가락 하나로 옮긴다.
  final bool isMovable;

  /// 누른 것. 빈 자리면 null이다.
  final ValueChanged<StoryItem?> onTap;
  final ValueChanged<StoryDrag?> onDrag;

  @override
  State<StoryBoard> createState() => _StoryBoardState();
}

class _StoryBoardState extends State<StoryBoard> {
  final _fingers = <int, Offset>{};

  /// 만지는 것. null이면 사진이다.
  String? _target;
  bool _hasMoved = false, _isOver = false;
  Placed _now = const Placed(), _from = const Placed();
  List<Offset> _start = const [];

  double get _scale => context.size!.width / storySize.width;

  Placed _placedOf(String? id) => id == null ? widget.art.photo : widget.art.find(id)?.at ?? const Placed();

  /// 이 자리의 맨 위에 있는 것.
  String? _hit(Offset spot) {
    final scale = _scale;
    for (final item in widget.art.layered.reversed) {
      final away = spot / scale - item.at.center;
      final turned = Offset(
        away.dx * cos(item.at.angle) + away.dy * sin(item.at.angle),
        away.dy * cos(item.at.angle) - away.dx * sin(item.at.angle),
      );
      final size = item.look.size * item.at.scale;
      if (turned.dx.abs() <= max(size.width, _minTouch / scale) / 2 &&
          turned.dy.abs() <= max(size.height, _minTouch / scale) / 2) {
        return item.id;
      }
    }
    return null;
  }

  void _move(String? id, Placed next) {
    final isPhoto = id == null, look = widget.art.find(id ?? '')?.look;
    // 답하는 스티커는 읽고 누를 수 있게 너무 작거나 사진보다 크지 않게 한다
    final (least, most) = switch (look) {
      _ when isPhoto => (.2, 4.0),
      AskLook(:final size) => (.5, min(storySize.width / size.width, storySize.height / size.height)),
      _ => (.15, 8.0),
    };
    _now = Placed(
      center: Offset(
        next.center.dx.clamp(0, storySize.width).toDouble(),
        next.center.dy.clamp(0, storySize.height).toDouble(),
      ),
      scale: next.scale.clamp(min(least, most), most).toDouble(),
      angle: next.angle,
    );
    final art = widget.art;
    if (isPhoto) return widget.onArt(art.copyWith(photo: _now));
    if (art.find(id) case final item?) widget.onArt(art.lift(id).put(item.copyWith(at: _now)));
  }

  void _restart() {
    _from = _now;
    _start = _fingers.values.toList();
  }

  void _onDown(PointerDownEvent event) {
    if (widget.isStill || _fingers.length == 2) return;
    final hit = widget.isMovable ? null : _hit(event.localPosition);
    if (_fingers.isEmpty) {
      _target = hit;
      _hasMoved = false;
      _now = _placedOf(hit);
    } else if (hit != null && _target == null && !_hasMoved) {
      // 두 손가락 가운데 하나라도 얹은 것 위에 있으면 그것을 키운다
      _target = hit;
      _now = _placedOf(hit);
    }
    _fingers[event.pointer] = event.localPosition;
    _restart();
  }

  void _onMove(PointerMoveEvent event) {
    if (!_fingers.containsKey(event.pointer)) return;
    _fingers[event.pointer] = event.localPosition;
    final to = _fingers.values.toList(), scale = _scale;
    if (!_hasMoved &&
        [for (final (index, spot) in to.indexed) (spot - _start[index]).distance].every((it) => it < _slop)) {
      return;
    }
    if (to.length == 1) {
      if (_target == null && !widget.isMovable) {
        _hasMoved = true;
        return;
      }
      _move(_target, _from.copyWith(center: _from.center + (to[0] - _start[0]) / scale));
    } else {
      final before = _start[0] - _start[1], after = to[0] - to[1];
      final grow = after.distance / max(1, before.distance), turn = after.direction - before.direction;
      // 두 손가락의 가운데를 축으로 키우고 돌린다
      final away = _from.center - (_start[0] + _start[1]) / 2 / scale;
      _move(
        _target,
        Placed(
          center:
              (to[0] + to[1]) / 2 / scale +
              Offset(away.dx * cos(turn) - away.dy * sin(turn), away.dx * sin(turn) + away.dy * cos(turn)) * grow,
          scale: _from.scale * grow,
          angle: _straighten(_from.angle + turn),
        ),
      );
    }
    _hasMoved = true;
    final target = _target;
    if (target == null) return;
    final board = context.size!;
    final isOver = to.length == 1 && (to[0] - Offset(board.width / 2, board.height - _bin)).distance < _near;
    if (isOver && !_isOver) AppHaptics.light();
    _isOver = isOver;
    widget.onDrag((id: target, isOver: isOver));
  }

  void _onUp(PointerEvent event) {
    if (_fingers.remove(event.pointer) == null) return;
    if (_fingers.isNotEmpty) return _restart();
    final target = _target;
    if (!_hasMoved && event is PointerUpEvent) {
      widget.onTap(target == null ? null : widget.art.find(target));
    } else if (_isOver && target != null) {
      widget.onArt(widget.art.remove(target));
    }
    _isOver = false;
    widget.onDrag(null);
  }

  /// 화면 낭독기로 옮기고 키우고 돌리고 지운다.
  Map<CustomSemanticsAction, VoidCallback> _actions(StoryItem item) {
    const step = 72.0, grow = 1.2, turn = pi / 12;
    final at = item.at;
    return {
      for (final (label, next) in [
        ('위로 옮기기', at.copyWith(center: at.center.translate(0, -step))),
        ('아래로 옮기기', at.copyWith(center: at.center.translate(0, step))),
        ('왼쪽으로 옮기기', at.copyWith(center: at.center.translate(-step, 0))),
        ('오른쪽으로 옮기기', at.copyWith(center: at.center.translate(step, 0))),
        ('키우기', at.copyWith(scale: at.scale * grow)),
        ('줄이기', at.copyWith(scale: at.scale / grow)),
        ('왼쪽으로 돌리기', at.copyWith(angle: at.angle - turn)),
        ('오른쪽으로 돌리기', at.copyWith(angle: at.angle + turn)),
      ])
        CustomSemanticsAction(label: label): () => _move(item.id, next),
      const CustomSemanticsAction(label: '지우기'): () => widget.onArt(widget.art.remove(item.id)),
    };
  }

  @override
  Widget build(BuildContext context) {
    final photo = widget.photo;
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: ColoredBox(
        color: Colors.black,
        child: LayoutBuilder(
          builder: (_, box) {
            final scale = box.maxWidth / storySize.width;
            return Stack(
              fit: StackFit.expand,
              children: [
                Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: _onDown,
                  onPointerMove: _onMove,
                  onPointerUp: _onUp,
                  onPointerCancel: _onUp,
                  child: photo == null
                      ? null
                      : Semantics(
                          label: '올릴 사진',
                          image: true,
                          child: RepaintBoundary(
                            child: CustomPaint(
                              painter: StoryPainter(photo, widget.shown, draft: widget.draft, live: widget.live),
                            ),
                          ),
                        ),
                ),
                if (!widget.isStill && !widget.isMovable)
                  for (final item in widget.art.layered)
                    Positioned.fromRect(
                      rect: Rect.fromCenter(
                        center: item.at.center * scale,
                        width: max(item.look.size.width * item.at.scale * scale, _minTouch),
                        height: max(item.look.size.height * item.at.scale * scale, _minTouch),
                      ),
                      child: Semantics(
                        container: true,
                        button: true,
                        label: item.look.label,
                        onTap: () => widget.onTap(item),
                        customSemanticsActions: _actions(item),
                        child: const SizedBox.expand(),
                      ),
                    ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// 손가락으로 돌리다 바로 선 근처면 바로 세운다.
double _straighten(double angle) {
  final straight = (angle / (pi / 2)).round() * (pi / 2);
  return (angle - straight).abs() < .05 ? straight : angle;
}

/// 끄는 동안 보이는 것: 보는 사람 화면에서 가려질 자리와 휴지통.
class StoryDragGuide extends StatelessWidget {
  const StoryDragGuide({super.key, required this.name, required this.face, required this.say, required this.isOver});

  final String name;
  final Widget face;
  final String say;
  final bool isOver;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: MediaQuery.withNoTextScaling(
        child: Stack(
          children: [
            Positioned(
              top: 8,
              left: 8,
              right: 8,
              child: Container(
                height: 3,
                decoration: BoxDecoration(
                  color: AppColors.onSolid.withValues(alpha: .5),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Positioned(
              top: 18.5,
              left: 11.5,
              right: 11.5,
              child: Opacity(
                opacity: .55,
                child: Row(
                  spacing: 12,
                  children: [
                    face,
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: FeedText.s14.medium.tint(AppColors.onSolid),
                      ),
                    ),
                    const LineIcon(FeedGlyph.more, size: 20, color: AppColors.onSolid),
                    const LineIcon(FeedGlyph.close, size: 20, color: AppColors.onSolid),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 20,
              right: 84,
              bottom: 18,
              child: Opacity(
                opacity: .55,
                child: Text(
                  say.isEmpty ? '한마디가 보이는 자리' : say,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: FeedText.s14.tint(AppColors.onSolid),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 67,
              child: Text(
                '여기에 놓으면 지워요',
                textAlign: TextAlign.center,
                style: FeedText.s14.strong
                    .tint(AppColors.onSolid)
                    .copyWith(shadows: const [Shadow(color: Color(0xB3000000), blurRadius: 6)]),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 19.5,
              child: Center(
                child: AnimatedScale(
                  scale: isOver ? 1.4 : 1,
                  duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : AppMotion.fast,
                  child: Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isOver ? FeedTone.like : const Color(0x40000000),
                      border: Border.all(color: AppColors.onSolid, width: 1.5),
                    ),
                    child: const LineIcon(FeedGlyph.trash, size: 20, color: AppColors.onSolid),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
