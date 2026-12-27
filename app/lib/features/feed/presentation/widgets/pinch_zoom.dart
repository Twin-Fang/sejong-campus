import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_motion.dart';

/// 두 손가락으로 벌리면 [child]가 화면 맨 위 층에서 커지며 손을 따라가고, 떼면 제자리로 돌아온다.
class PinchZoom extends StatefulWidget {
  const PinchZoom({super.key, required this.child});

  final Widget child;

  @override
  State<PinchZoom> createState() => _PinchZoomState();
}

class _PinchZoomState extends State<PinchZoom> with SingleTickerProviderStateMixin {
  static const _maxScale = 4.0;
  static const _veil = .6;

  /// 손을 뗀 뒤 제자리로 돌아가는 진행(1이면 손을 따라가는 중).
  late final _hold = AnimationController(vsync: this, value: 1)..addListener(() => _entry?.markNeedsBuild());
  OverlayEntry? _entry;
  Rect _rect = Rect.zero;
  Offset _from = Offset.zero;
  Offset _moved = Offset.zero;
  double _scale = 1;

  @override
  void dispose() {
    _remove();
    _hold.dispose();
    super.dispose();
  }

  void _remove() {
    _entry
      ?..remove()
      ..dispose();
    _entry = null;
  }

  void _start(Offset focal) {
    _remove();
    final box = context.findRenderObject()! as RenderBox;
    final overlay = Overlay.of(context, rootOverlay: true);
    final layer = overlay.context.findRenderObject()! as RenderBox;
    _rect = box.localToGlobal(Offset.zero, ancestor: layer) & box.size;
    _from = layer.globalToLocal(focal);
    _moved = Offset.zero;
    _scale = 1;
    _hold.value = 1;
    _entry = OverlayEntry(builder: _picture);
    overlay.insert(_entry!);
    setState(() {});
  }

  void _update(double scale, Offset moved) {
    _scale = scale.clamp(1, _maxScale);
    _moved = moved;
    _entry?.markNeedsBuild();
  }

  Future<void> _end() async {
    await _hold.animateTo(0, duration: AppMotion.of(context, AppMotion.fast), curve: AppMotion.standard);
    if (mounted) setState(_remove);
  }

  Widget _picture(BuildContext context) {
    final held = _hold.value, scale = 1 + (_scale - 1) * held, moved = _moved * held;
    final from = _from - _rect.topLeft;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Stack(
          children: [
            Positioned.fill(
              child: ColoredBox(color: Colors.black.withValues(alpha: _veil * (scale - 1).clamp(0, 1))),
            ),
            Positioned.fromRect(
              rect: _rect,
              child: Transform(
                transform: Matrix4.translationValues(
                  moved.dx + from.dx * (1 - scale),
                  moved.dy + from.dy * (1 - scale),
                  0,
                )..scaleByDouble(scale, scale, 1, 1),
                child: widget.child,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => RawGestureDetector(
    gestures: {
      _PinchRecognizer: GestureRecognizerFactoryWithHandlers<_PinchRecognizer>(
        _PinchRecognizer.new,
        (pinch) => pinch
          ..onStart = _start
          ..onUpdate = _update
          ..onEnd = _end,
      ),
    },
    child: Visibility.maintain(visible: _entry == null, child: widget.child),
  );
}

/// 손가락 두 개가 닿으면 바로 가져간다. ScaleGestureRecognizer는 한 손가락으로 끌어도 가져가서 넘기기와 스크롤을 막는다.
class _PinchRecognizer extends OneSequenceGestureRecognizer {
  void Function(Offset focal)? onStart;
  void Function(double scale, Offset moved)? onUpdate;
  VoidCallback? onEnd;

  final _points = <int, Offset>{};
  bool _isPinching = false;
  double _span = 1;
  Offset _focal = Offset.zero;

  Offset get _center => (_points.values.first + _points.values.last) / 2;

  double get _distance => max(1, (_points.values.first - _points.values.last).distance);

  @override
  void addAllowedPointer(PointerDownEvent event) {
    if (_points.length == 2) return;
    super.addAllowedPointer(event);
    _points[event.pointer] = event.position;
    if (_points.length < 2) return;
    _isPinching = true;
    _span = _distance;
    _focal = _center;
    resolve(GestureDisposition.accepted);
    onStart?.call(_focal);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerMoveEvent) {
      _points[event.pointer] = event.position;
      if (_isPinching) onUpdate?.call(_distance / _span, _center - _focal);
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      _points.remove(event.pointer);
      if (_isPinching) onEnd?.call();
      _isPinching = false;
      stopTrackingPointer(event.pointer);
    }
  }

  // 한 손가락으로 넘기거나 내리기 시작했으면 그 손가락은 세지 않는다
  @override
  void rejectGesture(int pointer) {
    _points.remove(pointer);
    stopTrackingPointer(pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _points.clear();
    resolve(GestureDisposition.rejected);
  }

  @override
  String get debugDescription => 'pinch';
}
