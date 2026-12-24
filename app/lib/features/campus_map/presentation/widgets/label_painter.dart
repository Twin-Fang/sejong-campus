import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../domain/entities/campus_geometry.dart';
import 'map_colors.dart';
import 'map_scene.dart';

const _numberGap = 24.0; // 번호 동그라미가 서로 닿지 않는 거리
const _allNumbersZoom = 1.5; // 이만큼 확대하면 행사가 없는 건물도 자리가 있으면 번호를 띄운다

/// 건물 번호, 행사 건물 이름, 길잡이 표시. 확대해도 글자 크기는 그대로이고 자리만 따라간다.
class LabelPainter extends CustomPainter {
  LabelPainter({
    required this.transform,
    required this.scene,
    required this.textScaler,
    required this.live,
    required this.selected,
  }) : super(repaint: transform);

  final TransformationController transform;
  final MapScene scene;
  final TextScaler textScaler;
  final Set<String> live;
  final Set<String> selected;

  @override
  void paint(Canvas canvas, Size size) {
    Offset onScreen(Offset p) => MatrixUtils.transformPoint(transform.value, p);
    final zoom = transform.value.getMaxScaleOnAxis();
    // 이미 글자가 놓인 자리. 겹치는 번호는 점으로 남기고 이름은 옆으로 비킨다
    final taken = <Rect>[];
    final marks = <({MapMark mark, Offset at, TextPainter text, Rect rect})>[];
    for (final m in scene.marks) {
      final mark = _layoutMark(m.mark, onScreen(m.at), size);
      var rect = mark.rect;
      // 앞의 이름표와 겹치면 그 위로 올린다
      for (final other in taken) {
        if (rect.overlaps(other)) rect = rect.translate(0, other.top - rect.bottom - 4);
      }
      marks.add((mark: mark.mark, at: mark.at, text: mark.text, rect: rect));
      taken.add(rect);
    }

    int rank(MapAnchor a) => selected.contains(a.building.name)
        ? 0
        : live.contains(a.building.name)
        ? 1
        : 2;
    final anchors = [...scene.anchors]
      ..sort((a, b) => rank(a) != rank(b) ? rank(a) - rank(b) : b.depth.compareTo(a.depth));
    final numbers = <({MapAnchor anchor, Offset at, bool shown})>[];
    for (final anchor in anchors) {
      final at = onScreen(anchor.at);
      final rect = Rect.fromCircle(center: at, radius: _numberGap / 2);
      final shown = rank(anchor) == 0 || ((rank(anchor) == 1 || zoom >= _allNumbersZoom) && !taken.any(rect.overlaps));
      if (shown) taken.add(rect);
      numbers.add((anchor: anchor, at: at, shown: shown));
    }

    // 먼저 고른 것(고름, 행사, 가까운 건물)이 위에 오게 거꾸로 그린다
    for (final number in numbers.reversed) {
      // 앞 건물에 가린 번호는 숨기지 않고 비치게 한다
      if (number.anchor.covered) canvas.saveLayer(null, Paint()..color = const Color(0x99000000));
      _number(canvas, number.anchor.building, number.at, number.shown);
      if (number.anchor.covered) canvas.restore();
    }
    for (final mark in marks) {
      _mark(canvas, mark);
    }
    for (final number in numbers) {
      final name = number.anchor.building.name;
      final isSelected = selected.contains(name);
      if (name.isEmpty || !(isSelected || live.contains(name))) continue;
      canvas.drawCircle(
        number.at,
        13,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = isSelected ? MapColors.edge : MapColors.live,
      );
      _name(canvas, name, number.at, isSelected, taken, size);
    }
  }

  TextPainter _text(String text, TextStyle style) => TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textScaler: textScaler,
  )..layout();

  void _number(Canvas canvas, CampusBuilding building, Offset at, bool shown) {
    final radius = shown ? 10.0 : 3.5;
    canvas
      ..drawCircle(at, radius + 1.5, Paint()..color = AppColors.onSolid)
      ..drawCircle(at, radius, Paint()..color = MapColors.live);
    if (!shown) return;
    final number = building.number;
    if (number != null) {
      final text = TextPainter(
        text: TextSpan(
          text: '$number',
          style: const TextStyle(fontSize: AppFont.s12, height: 1, fontWeight: AppFont.bold, color: AppColors.onSolid),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, at - text.size.center(Offset.zero));
      return;
    }
    // 번호가 없는 건물은 건물 아이콘을 넣는다
    canvas.drawPath(
      Path()
        ..moveTo(at.dx - 4, at.dy + 5)
        ..relativeLineTo(0, -10)
        ..relativeLineTo(8, 0)
        ..relativeLineTo(0, 10)
        ..moveTo(at.dx - 5.5, at.dy + 5)
        ..relativeLineTo(11, 0),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round
        ..color = AppColors.onSolid,
    );
  }

  ({MapMark mark, Offset at, TextPainter text, Rect rect}) _layoutMark(MapMark mark, Offset at, Size size) {
    final text = _text(mark.label, TextStyle(fontSize: AppFont.s13, fontWeight: AppFont.bold, color: MapColors.edge));
    final badge = mark.kind == MarkKind.station ? 22.0 : 0.0;
    final width = text.width + badge + 20, height = text.height + 6;
    // 끝에 걸친 역 이름은 화면 안으로 당긴다
    final visible = at.dx >= 0 && at.dx <= size.width;
    // 글자가 아주 커서 이름표가 화면보다 넓으면 왼쪽 끝에 맞춘다
    final left = visible
        ? (at.dx - width / 2).clamp(4.0, math.max<double>(4, size.width - width - 4))
        : at.dx - width / 2;
    return (mark: mark, at: at, text: text, rect: Rect.fromLTWH(left, at.dy - height - 8, width, height));
  }

  void _mark(Canvas canvas, ({MapMark mark, Offset at, TextPainter text, Rect rect}) m) {
    final edge = Paint()..color = MapColors.edge;
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = MapColors.edge;
    final plate = RRect.fromRectAndRadius(m.rect, const Radius.circular(AppRadius.r2));
    canvas
      ..drawRRect(plate, Paint()..color = MapColors.building)
      ..drawRRect(plate, border);
    if (m.mark.kind == MarkKind.gate) canvas.drawCircle(m.at, 4, edge);
    var x = m.rect.left + 10;
    if (m.mark.kind == MarkKind.station) {
      // 7호선 번호와 땅 위의 점
      final centre = Offset(x + 6, m.rect.center.dy);
      canvas
        ..drawCircle(centre, 9, edge)
        ..drawCircle(m.at, 5, Paint()..color = MapColors.building)
        ..drawCircle(m.at, 5, border..strokeWidth = 3);
      final seven = _text(
        '7',
        TextStyle(fontSize: AppFont.s11, height: 1, fontWeight: AppFont.bold, color: MapColors.building),
      );
      seven.paint(canvas, centre - seven.size.center(Offset.zero));
      x += 22;
    }
    m.text.paint(canvas, Offset(x, m.rect.top + 3));
  }

  void _name(Canvas canvas, String name, Offset at, bool isSelected, List<Rect> taken, Size size) {
    final style = TextStyle(
      fontSize: isSelected ? AppFont.s16 : AppFont.s14,
      fontWeight: isSelected ? AppFont.extraBold : AppFont.bold,
    );
    final text = _text(name, style.copyWith(color: MapColors.edge));
    // 바탕색 테두리를 둘러 건물과 길 위에서도 읽히게 한다
    final halo = _text(
      name,
      style.copyWith(
        foreground: Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeJoin = StrokeJoin.round
          ..color = AppColors.light.bgDefault,
      ),
    );
    final Size(:width, :height) = text.size;
    // 건물 위, 아래, 오른쪽, 왼쪽, 더 위, 더 아래 가운데 비어 있는 첫 자리
    final spots = [
      Offset(-width / 2, -16 - height),
      Offset(-width / 2, 16),
      Offset(16, -height / 2),
      Offset(-16 - width, -height / 2),
      Offset(-width / 2, -20 - height * 2),
      Offset(-width / 2, 20 + height),
    ].map((offset) => at + offset & text.size);
    final spot = spots.firstWhere(
      (r) => r.left >= 0 && r.right <= size.width && r.top >= 0 && !taken.any(r.overlaps),
      orElse: () => spots.first,
    );
    taken.add(spot);
    halo.paint(canvas, spot.topLeft);
    text.paint(canvas, spot.topLeft);
  }

  @override
  bool shouldRepaint(LabelPainter old) => true;
}
