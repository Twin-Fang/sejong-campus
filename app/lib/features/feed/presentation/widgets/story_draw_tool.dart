import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/widgets/line_icon.dart';
import '../feed_tone.dart';
import '../story_ink.dart';
import 'story_tool_parts.dart';

const _icons = {
  StoryPen.pen: FeedGlyph.pen,
  StoryPen.arrow: FeedGlyph.send,
  StoryPen.marker: FeedGlyph.marker,
  StoryPen.neon: FeedGlyph.neon,
  StoryPen.eraser: FeedGlyph.eraser,
};

/// 고른 그리기 도구. 굵기는 스토리 사진의 칸이다.
typedef StoryBrush = ({StoryPen pen, Color color, double size});

const StoryBrush firstBrush = (pen: StoryPen.pen, color: Color(0xFFFFFFFF), size: 22);

/// 그리기. 그리는 중인 획([live])은 손을 떼면 [onStroke]로 넘긴다.
class StoryDrawTool extends StatefulWidget {
  const StoryDrawTool({
    super.key,
    required this.brush,
    required this.onBrush,
    required this.width,
    required this.live,
    required this.onLive,
    required this.onStroke,
    required this.onUndo,
    required this.onDone,
    required this.onDropper,
  });

  final StoryBrush brush;
  final ValueChanged<StoryBrush> onBrush;

  /// 사진 판의 너비.
  final double width;
  final Stroke? live;
  final ValueChanged<Stroke?> onLive;
  final ValueChanged<Stroke> onStroke;

  /// 그린 것이 없으면 null이다.
  final VoidCallback? onUndo;
  final VoidCallback onDone;
  final VoidCallback onDropper;

  @override
  State<StoryDrawTool> createState() => _StoryDrawToolState();
}

class _StoryDrawToolState extends State<StoryDrawTool> {
  int? _finger;

  /// 한 화면이 그려지는 사이에 손가락이 여러 번 움직여도 점을 놓치지 않게 여기에 모은다.
  Stroke? _stroke;

  Offset _spot(PointerEvent event) => event.localPosition * (1080 / widget.width);

  void _onUp(PointerEvent event) {
    if (_finger != event.pointer) return;
    _finger = null;
    if (_stroke case final stroke?) widget.onStroke(stroke);
    _stroke = null;
    widget.onLive(null);
  }

  @override
  Widget build(BuildContext context) {
    final StoryDrawTool(:brush, :onBrush, :live) = widget;
    final board = widget.width * 16 / 9;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: board,
          child: Semantics(
            label: '그리는 자리',
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (event) {
                if (_finger != null) return;
                _finger = event.pointer;
                widget.onLive(
                  _stroke = Stroke(pen: brush.pen, color: brush.color, size: brush.size, points: [_spot(event)]),
                );
              },
              onPointerMove: (event) {
                if (_finger == event.pointer) widget.onLive(_stroke = _stroke!.to(_spot(event)));
              },
              onPointerUp: _onUp,
              onPointerCancel: _onUp,
            ),
          ),
        ),
        if (live == null) ...[
          if (widget.onUndo case final onUndo?) // 폭이 좁으면 옆의 도구와 겹쳐서 키우지 않는다
            StoryAct('되돌리기', onTap: onUndo, maxScale: 1),
          StoryAct('완료', isMain: true, onTap: widget.onDone),
          Positioned(
            top: 4.5,
            left: 0,
            right: 0,
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [for (final pen in StoryPen.values) _penButton(pen)],
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: 209.5,
            child: StorySlider(
              label: '굵기',
              min: 8,
              max: 90,
              value: brush.size,
              onChanged: (size) => onBrush((pen: brush.pen, color: brush.color, size: size)),
            ),
          ),
          if (brush.pen != StoryPen.eraser)
            Positioned(
              left: 7.5,
              right: 7.5,
              top: board + 5,
              child: StoryPalette(
                isRound: true,
                value: brush.color,
                onPicked: (color) => onBrush((pen: brush.pen, color: color, size: brush.size)),
                onDropper: widget.onDropper,
              ),
            ),
        ],
      ],
    );
  }

  Widget _penButton(StoryPen pen) {
    final StoryDrawTool(:brush, :onBrush) = widget;
    final isPicked = pen == brush.pen;
    return Semantics(
      button: true,
      selected: isPicked,
      label: pen.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          AppHaptics.select();
          onBrush((pen: pen, color: brush.color, size: brush.size));
        },
        child: SizedBox(
          width: 46,
          height: 44,
          child: Center(
            child: Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isPicked ? AppColors.onSolid : null,
                border: Border.all(color: AppColors.onSolid, width: 2),
              ),
              child: LineIcon(
                _icons[pen]!,
                size: 16,
                strokeWidth: 2.6,
                filled: pen == StoryPen.pen || pen == StoryPen.marker,
                color: isPicked ? FeedTone.ink : AppColors.onSolid,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
