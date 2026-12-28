import 'dart:math';
import 'dart:ui' as ui;

import 'story_art.dart';

enum StoryPen {
  pen('펜'),
  arrow('화살표'),
  marker('형광펜'),
  neon('네온'),
  eraser('지우개');

  const StoryPen(this.label);

  final String label;
}

/// 한 획.
class Stroke {
  const Stroke({required this.pen, required this.color, required this.size, required this.points});

  final StoryPen pen;
  final ui.Color color;
  final double size;
  final List<ui.Offset> points;

  Stroke to(ui.Offset point) => Stroke(pen: pen, color: color, size: size, points: [...points, point]);

  void paint(ui.Canvas canvas) {
    final first = points.first, last = points.last;
    final path = ui.Path()..moveTo(first.dx, first.dy);
    // 점 사이의 가운데를 이어 부드럽게 한다
    for (var index = 1; index < points.length - 1; index++) {
      final now = points[index], middle = (now + points[index + 1]) / 2;
      path.quadraticBezierTo(now.dx, now.dy, middle.dx, middle.dy);
    }
    // 톡 찍은 점도 보이게 조금 긋는다
    path.lineTo(last.dx + (points.length > 1 ? 0 : (pen == StoryPen.marker ? size : .1)), last.dy);
    if (pen == StoryPen.arrow && points.length > 1) {
      final back = points.lastWhere((point) => (last - point).distance > size * 2, orElse: () => first);
      final way = (last - back).direction, head = size * 2 + 40;
      final left = last - ui.Offset.fromDirection(way - .75, head),
          right = last - ui.Offset.fromDirection(way + .75, head);
      path
        ..moveTo(left.dx, left.dy)
        ..lineTo(last.dx, last.dy)
        ..lineTo(right.dx, right.dy);
    }
    ui.Paint line(double width, ui.Color color) => ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeCap = pen == StoryPen.marker ? ui.StrokeCap.butt : ui.StrokeCap.round
      ..strokeJoin = ui.StrokeJoin.round
      ..strokeWidth = width
      ..color = color;
    switch (pen) {
      case StoryPen.pen || StoryPen.arrow:
        canvas.drawPath(path, line(size, color));
      case StoryPen.marker:
        canvas.drawPath(path, line(size * 1.4, color.withValues(alpha: .5)));
      case StoryPen.neon:
        final glow = line(size, color)..maskFilter = ui.MaskFilter.blur(ui.BlurStyle.normal, size * .8);
        canvas
          ..drawPath(path, glow)
          ..drawPath(path, glow)
          ..drawPath(path, line(size, color))
          ..drawPath(path, line(size * .5, const ui.Color(0xFFFFFFFF)));
      case StoryPen.eraser:
        canvas.drawPath(path, line(size * 1.6, const ui.Color(0xFF000000))..blendMode = ui.BlendMode.dstOut);
    }
  }
}

/// 끝난 획을 그려 둔 그림. 그리는 동안 앞의 획을 다시 그리지 않는다.
ui.Image? _dried;
List<Stroke> _driedStrokes = const [];

/// 그려 둔 그림을 버린다.
void clearInk() {
  _dried?.dispose();
  _dried = null;
  _driedStrokes = const [];
}

/// 획을 모두 그린다. [live]는 그리는 중인 획이다.
void paintInk(ui.Canvas canvas, List<Stroke> strokes, Stroke? live) {
  if (strokes.isEmpty && live == null) return;
  if (!identical(strokes, _driedStrokes)) _dry(strokes);
  final dried = _dried;
  // 지우개가 아래의 사진까지 지우지 않게 따로 그려 얹는다
  if (live != null) canvas.saveLayer(null, ui.Paint());
  if (dried != null) {
    canvas.drawImage(dried, ui.Offset.zero, ui.Paint()..filterQuality = ui.FilterQuality.medium);
  }
  if (live == null) return;
  live.paint(canvas);
  canvas.restore();
}

void _dry(List<Stroke> strokes) {
  final before = _driedStrokes, count = min(before.length, strokes.length);
  final isMore =
      strokes.length > before.length &&
      [for (var i = 0; i < count; i++) identical(before[i], strokes[i])].every((it) => it);
  if (!isMore) clearInk();
  final recorder = ui.PictureRecorder(), canvas = ui.Canvas(recorder), old = _dried;
  if (old != null) canvas.drawImage(old, ui.Offset.zero, ui.Paint());
  for (final stroke in strokes.skip(isMore ? count : 0)) {
    stroke.paint(canvas);
  }
  final picture = recorder.endRecording();
  _dried = strokes.isEmpty ? null : picture.toImageSync(storySize.width.round(), storySize.height.round());
  _driedStrokes = strokes;
  picture.dispose();
  old?.dispose();
}
