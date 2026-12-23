// 상태 화면과 첫 설정의 입체 그림 다섯 가지. web/components/state/solidScenes.ts와 같은 값이다.
// 두께는 같은 모양을 겹쳐서 내고, 색은 두 톤 면으로만 낸다.
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 그림 하나의 좌표 크기.
const solidSize = Size(240, 180);

const _stroke = 2.0;
const _turn = math.pi * 2;

enum SolidScene {
  /// 핀이 한 바퀴 돌며 뛴다: 없는 주소, 목표.
  lost(2.6, _lost),

  /// 돋보기가 줄을 하나씩 짚는다: 못 찾음, 확인.
  gone(4.8, _gone),

  /// 책갈피가 돌고 반짝인다: 저장.
  saved(3.2, _saved),

  /// 플러그가 부딪혔다 튕겨 나온다: 연결하지 못함.
  fail(2.8, _fail),

  /// 고깔이 흔들리다 선다: 화면이나 서버 오류.
  crash(3.4, _crash);

  const SolidScene(this.period, this._draw);

  /// 한 번의 행동이 걸리는 초.
  final double period;

  /// p는 이번 바퀴에서 지난 초, t는 처음부터 지난 초.
  final void Function(_Pen pen, double p, double t) _draw;
}

/// 앞면, 옆면, 종이, 종이의 옆면. 웹의 SEED 색 단계와 같은 값이다.
class SolidColors {
  const SolidColors._(this.face, this.side, this.paper, this.edge);

  final Color face;
  final Color side;
  final Color paper;
  final Color edge;

  static const _light = SolidColors._(Color(0xFFC3002F), Color(0xFF870021), Color(0xFFEEEFF1), Color(0xFFD1D3D8));
  static const _dark = SolidColors._(Color(0xFFC9254A), Color(0xFF8C1E36), Color(0xFF5B606A), Color(0xFF2B2E35));

  static SolidColors of(Brightness brightness) => brightness == Brightness.dark ? _dark : _light;
}

class SolidPainter extends CustomPainter {
  SolidPainter(this.scene, this.seconds, this.colors) : super(repaint: seconds);

  final SolidScene scene;
  final ValueNotifier<double> seconds;
  final SolidColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.height / solidSize.height);
    scene._draw(_Pen(canvas, colors), seconds.value % scene.period, seconds.value);
  }

  @override
  bool shouldRepaint(SolidPainter old) => scene != old.scene || colors != old.colors;
}

class _Pen {
  const _Pen(this.canvas, this.colors);

  final Canvas canvas;
  final SolidColors colors;

  /// 두께가 [depth]인 모양 하나. [turn]은 옆으로 돌린 각도(라디안), [rot]은 기울인 각도(도)다.
  /// [marks]는 앞면 위에 얹은 무늬라 앞면과 같이 움직인다.
  void solid(
    Path shape,
    Color face,
    Color side,
    int depth,
    double x,
    double y, {
    double turn = 0,
    double rot = 0,
    double sx = 1,
    double sy = 1,
    List<(Path, Color)> marks = const [],
  }) {
    final place = Matrix4.translationValues(x, y, 0)
      ..rotateZ(rot * math.pi / 180)
      ..multiply(Matrix4.diagonal3Values(sx, sy, 1));
    final lean = math.sin(turn) * depth * .9, width = math.cos(turn);
    // 모양을 먼저 옮긴 뒤에 선을 그어야 옆으로 90도 돌았을 때도 두께가 남는다
    Path at(Path path, double k) => path.transform(
      (place.clone()
            ..multiply(Matrix4.translationValues(lean * k, k * depth * .25, 0))
            ..multiply(Matrix4.diagonal3Values(width, 1, 1)))
          .storage,
    );
    void layer(double k, Color color) {
      final path = at(shape, k);
      canvas
        ..drawPath(path, Paint()..color = color)
        ..drawPath(
          path,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = _stroke
            ..strokeJoin = StrokeJoin.round,
        );
    }

    for (var i = 0; i < depth; i++) {
      layer(1 - i / depth, side);
    }
    layer(0, face);
    for (final (path, color) in marks) {
      canvas.drawPath(at(path, 0), Paint()..color = color);
    }
  }
}

double _part(double p, double from, double to) => ((p - from) / (to - from)).clamp(0.0, 1.0);
double _ease(double u) => u * u * (3 - 2 * u);
double _mix(double a, double b, double u) => a + (b - a) * u;
// 착지 뒤에 눌렸다가 잦아든다
double _wobble(double u) => u < 0 ? 0 : math.exp(-9 * u) * math.sin(18 * u);
double _bump(double u, double length) => u < 0 || u > length ? 0 : math.sin(math.pi * u / length);

/// 웹 그림의 선(d)을 읽는다. 여기서 쓰는 대문자 명령(M L H V C A Z)만 안다.
Path _path(String d, {bool hollow = false}) {
  final path = Path()..fillType = hollow ? PathFillType.evenOdd : PathFillType.nonZero;
  var x = 0.0, y = 0.0;
  for (final part in RegExp(r'([MLHVCAZ])([^MLHVCAZ]*)').allMatches(d)) {
    final n = [for (final m in RegExp(r'-?\d*\.?\d+').allMatches(part[2]!)) double.parse(m[0]!)];
    switch (part[1]) {
      case 'Z':
        path.close();
      case 'H':
        path.lineTo(x = n[0], y);
      case 'V':
        path.lineTo(x, y = n[0]);
      case 'C':
        for (var i = 0; i < n.length; i += 6) {
          path.cubicTo(n[i], n[i + 1], n[i + 2], n[i + 3], x = n[i + 4], y = n[i + 5]);
        }
      case 'A':
        for (var i = 0; i < n.length; i += 7) {
          path.arcToPoint(
            Offset(x = n[i + 5], y = n[i + 6]),
            radius: Radius.elliptical(n[i], n[i + 1]),
            largeArc: n[i + 3] == 1,
            clockwise: n[i + 4] == 1,
          );
        }
      case final command:
        for (var i = 0; i < n.length; i += 2) {
          x = n[i];
          y = n[i + 1];
          command == 'M' && i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
        }
    }
  }
  return path;
}

Path _ring(double outer, double inner) => Path()
  ..fillType = PathFillType.evenOdd
  ..addOval(Rect.fromCircle(center: Offset.zero, radius: outer))
  ..addOval(Rect.fromCircle(center: Offset.zero, radius: inner));

final _tile = _path('M-70-12 0-34 70-12 0 14Z');
final _pin = _path('M0 0C-10-14-42-40-42-68A42 42 0 1 1 42-68C42-40 10-14 0 0Z', hollow: true)
  ..addOval(Rect.fromCircle(center: const Offset(0, -68), radius: 16));

void _lost(_Pen pen, double p, double t) {
  final colors = pen.colors;
  final u = _part(p, .68, 1.43), land = p - 1.43;
  var squash = .12 * _ease(_part(p, .5, .68));
  if (p >= .68) squash = _mix(.12, -.09 * (1 - 2 * u).abs(), _part(p, .68, .75));
  if (land >= 0) squash = .34 * _wobble(land) - .09 * (1 - _part(p, 1.43, 1.48));
  final dip = 14 * _wobble(land);
  pen
    ..solid(_tile, colors.paper, colors.edge, 10, 120, 158 + dip)
    ..solid(
      _pin,
      colors.face,
      colors.side,
      16,
      120,
      146 + dip - 4 * 48 * u * (1 - u),
      turn: u < 1 ? _turn * _ease(u) : 0,
      sx: 1 + squash * .7,
      sy: 1 - squash,
    );
}

final _paper = _path('M-46-62H26L46-42V56A8 8 0 0 1 38 64H-38A8 8 0 0 1-46 56Z');
final _lines = [
  for (final (y, width) in const [(-30.0, 56.0), (-8.0, 56.0), (14.0, 34.0)])
    Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-30, y, width, 8), const Radius.circular(4))),
];
final _handle = _path('M16 24 24 16 54 46A6 6 0 0 1 46 54Z');
final _lens = _ring(34, 21);
const _spots = [Offset(138, 104), Offset(96, 64), Offset(128, 86), Offset(94, 108)];

void _gone(_Pen pen, double p, double t) {
  final colors = pen.colors;
  final i = p ~/ 1.2 % 4, u = _ease(_part(p % 1.2, .55, 1.2)), hop = math.sin(math.pi * u);
  final from = _spots[i], to = _spots[(i + 1) % 4];
  final at = Offset.lerp(from, to, u)! - Offset(0, 9 * hop), rot = (to.dx - from.dx) * .16 * hop;
  pen
    ..solid(
      _paper,
      colors.paper,
      colors.edge,
      10,
      108,
      92,
      turn: .18,
      marks: [for (final line in _lines) (line, colors.edge)],
    )
    ..solid(_handle, colors.side, colors.side, 10, at.dx, at.dy, rot: rot)
    ..solid(_lens, colors.face, colors.side, 10, at.dx, at.dy, rot: rot);
}

final _book = _path('M-32-58H32A10 10 0 0 1 42-48V58L0 30-42 58V-48A10 10 0 0 1-32-58Z');
final _star = _path('M0-12C2-4 4-2 12 0 4 2 2 4 0 12-2 4-4 2-12 0-4-2-2-4 0-12Z');
const _stars = [Offset(50, 44), Offset(194, 66), Offset(176, 148)];

void _saved(_Pen pen, double p, double t) {
  final colors = pen.colors;
  final u = _part(p, .6, 1.55);
  pen.solid(
    _book,
    colors.face,
    colors.side,
    18,
    120,
    92 + math.sin(t * 2.2) * 4 - 4 * 20 * u * (1 - u),
    turn: .28 + (u < 1 ? _turn * _ease(u) : 0),
  );
  for (final (i, at) in _stars.indexed) {
    final k = .6 + .65 * _bump(p - 1.35 - i * .16, .55);
    pen.solid(_star, colors.face, colors.side, 5, at.dx, at.dy, sx: k, sy: k);
  }
}

final _plug = _path(
  'M-70-8H-34V-28A8 8 0 0 1-26-36H0A8 8 0 0 1 8-28V-22H22A5 5 0 0 1 22-12H8V12H22A5 5 0 0 1 22 22H8V28A8 8 0 0 1 0 36'
  'H-26A8 8 0 0 1-34 28V8H-70A8 8 0 0 1-70-8Z',
);
final _socket = _path(
  'M70-8H34V-28A8 8 0 0 0 26-36H0A8 8 0 0 0-8-28V28A8 8 0 0 0 0 36H26A8 8 0 0 0 34 28V8H70A8 8 0 0 0 70-8Z',
);
final _spark = _path('M4-22-10 4H0L-4 22 12-6H2Z');

void _fail(_Pen pen, double p, double t) {
  final colors = pen.colors;
  final hit = p - .85;
  var go = -7 * _ease(_part(p, .1, .5));
  if (p >= .5) go = _mix(-7, 34, math.pow(_part(p, .5, .85), 2).toDouble());
  if (hit >= 0) go = 34 * math.exp(-4.5 * hit) * math.cos(9 * hit) * (1 - _part(p, 2.2, 2.8));
  pen
    ..solid(_plug, colors.face, colors.side, 14, 57 + go, 100, turn: .3)
    ..solid(_socket, colors.paper, colors.edge, 14, 169 - go, 100, turn: -.3);
  final k = 1.25 * _bump(hit, .45);
  if (k > .05) pen.solid(_spark, colors.face, colors.side, 4, 120, 50, rot: 8, sx: k, sy: k);
}

final _plate = _path('M-58-9A8 8 0 0 1-50-17H50A8 8 0 0 1 58-9V0H-58Z');
final _cone = _path('M-42-16-13-112A14 8 0 0 1 13-112L42-16Z');
final _stripes = [_path('M-29-58H29L33-44H-33Z'), _path('M-19-90H19L23-76H-23Z')];

void _crash(_Pen pen, double p, double t) {
  final colors = pen.colors;
  // 흔들림 폭이 줄수록 한 번 오가는 시간도 짧아진다
  var from = .5, angle = 0.0;
  for (final amp in const [13.0, -9.0, 6.0, -3.5, 2.0, -1.0]) {
    final length = .12 * math.sqrt(amp.abs()), u = (p - from) / length;
    if (u >= 0 && u < 1) angle = amp * 4 * u * (1 - u);
    from += length;
  }
  // 밑판의 모서리를 축으로 흔들린다
  final pivot = Offset(angle > 0 ? 178 : 62, 166);
  pen.canvas
    ..save()
    ..translate(pivot.dx, pivot.dy)
    ..rotate(angle * math.pi / 180)
    ..translate(-pivot.dx, -pivot.dy);
  pen
    ..solid(_plate, colors.face, colors.side, 14, 120, 166, turn: .35)
    ..solid(
      _cone,
      colors.face,
      colors.side,
      16,
      120,
      164,
      turn: .35,
      marks: [for (final stripe in _stripes) (stripe, colors.paper)],
    );
  pen.canvas.restore();
}
