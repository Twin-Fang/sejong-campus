import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../domain/entities/campus_geometry.dart';
import 'map_colors.dart';
import 'map_scene.dart';

/// 땅과 건물. 글자는 확대해도 크기가 같도록 LabelPainter가 따로 그린다.
class MapPainter extends CustomPainter {
  const MapPainter({
    required this.geometry,
    required this.scene,
    required this.colors,
    required this.live,
    required this.selected,
  });

  final CampusGeometry geometry;
  final MapScene scene;
  final MapColors colors;
  final Set<String> live;
  final Set<String> selected;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    scene.applyGround(canvas);
    _ground(canvas);
    canvas.restore();

    final fill = Paint();
    // 굵기 0은 확대해도 늘 1픽셀이다
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0;
    for (final solid in scene.solids) {
      final name = solid.building?.name;
      final isSelected = selected.contains(name), isLive = live.contains(name);
      final body = solid.building == null
          ? colors.land
          : isSelected
          ? colors.edge
          : isLive
          ? colors.live
          : colors.building;
      edge.color = isSelected
          ? colors.building
          : isLive
          ? colors.live
          : colors.edge.withValues(alpha: solid.building == null ? .12 : .8);
      for (final face in solid.faces) {
        // 둘레 건물은 땅과 같은 색이라 윗면도 살짝 어둡게 해야 보인다
        final shade = solid.building == null ? face.shade + .02 : face.shade;
        canvas.drawPath(face.path, fill..color = Color.lerp(body, Colors.black, shade)!);
        if (face.outline) canvas.drawPath(face.path, edge);
      }
    }
  }

  void _ground(Canvas canvas) {
    final fill = Paint();
    void area(List<MapPoint> points, Color color) => canvas.drawPath(_path(points)..close(), fill..color = color);
    void line(List<MapPoint> points, Color color, double width) => canvas.drawPath(
      _path(points),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );

    area(geometry.boundary, colors.land);
    for (final green in geometry.green) {
      area(green, colors.green);
    }
    for (final water in geometry.water) {
      area(water, colors.water);
    }
    for (final road in geometry.roads) {
      line(road.points, colors.road, road.width);
    }
    area(geometry.field, colors.field);
    for (final lane in geometry.lanes) {
      line(lane, colors.lane, 6);
    }
    for (final walk in geometry.walks) {
      line(walk, colors.walk, 1.6);
    }
    for (final steps in geometry.steps) {
      line(steps, colors.steps, 3);
    }
    if (!colors.glow) return;
    for (final building in geometry.buildings.where((b) => live.contains(b.name))) {
      final points = building.blocks.first.footprint;
      final x = points.fold(0.0, (sum, p) => sum + p.$1) / points.length;
      final z = points.fold(0.0, (sum, p) => sum + p.$2) / points.length;
      final radius = points.map((p) => Offset(p.$1 - x, p.$2 - z).distance).reduce(math.max) * 2.2;
      final centre = Offset(x, z);
      canvas.drawCircle(
        centre,
        radius,
        Paint()
          ..shader = RadialGradient(colors: [colors.live.withValues(alpha: .45), colors.live.withValues(alpha: 0)])
              .createShader(Rect.fromCircle(center: centre, radius: radius)),
      );
    }
  }

  Path _path(List<MapPoint> points) => Path()..addPolygon([for (final (x, z) in points) Offset(x, z)], false);

  @override
  bool shouldRepaint(MapPainter old) => true;
}
