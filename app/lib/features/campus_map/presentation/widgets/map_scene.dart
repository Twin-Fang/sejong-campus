import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../domain/entities/campus_geometry.dart';

// 처음 시점: 정문에서 캠퍼스 가운데를 바라보는 방향에서 시계 방향으로 12도 더 돌렸다(웹 scene.js와 같다)
final double defaultTurn = -math.atan2(111, 105) - 12 * math.pi / 180;

/// 내려다보는 각도. 3D는 비스듬히, 2D는 바로 위에서 본다.
const tiltedElevation = 32 * math.pi / 180;
const flatElevation = math.pi / 2;
const _contextHeight = 9.0;

/// 면 하나. [shade]는 빛을 덜 받는 정도이고, [outline]이면 모서리를 긋는다.
typedef MapFace = ({Path path, double shade, bool outline});

/// 땅에 세운 건물 하나의 면들. 둘레 건물은 [building]이 null이다.
typedef MapSolid = ({CampusBuilding? building, List<MapFace> faces, double depth});

/// 번호와 이름이 붙는 자리. [covered]는 앞 건물에 가렸는지다.
typedef MapAnchor = ({CampusBuilding building, Offset at, double depth, bool covered});

/// 지도 자료를 화면 크기에 맞춰 [turn]만큼 돌리고 [elevation]에서 내려다본 그림.
/// [moving]이면 움직이는 도중이라, 오래 걸리는 가림 계산을 건너뛴다.
class MapScene {
  MapScene(CampusGeometry geometry, Size size, {required this.turn, required double elevation, bool moving = false})
    : _sinEl = math.sin(elevation),
      _cosEl = elevation == flatElevation ? 0 : math.cos(elevation) {
    // 돌려도 크기와 가운데가 그대로이게, 화면에 맞추는 것은 늘 처음 방향으로 잰다
    final c = math.cos(defaultTurn), s = math.sin(defaultTurn);
    Offset atFirst(MapPoint p) => Offset(p.$1 * c + p.$2 * s, -p.$1 * s + p.$2 * c);
    final box = [for (final p in geometry.boundary) atFirst(p), for (final m in geometry.marks) atFirst(m.at)];
    final xs = box.map((p) => p.dx), ys = box.map((p) => p.dy * _sinEl);
    final left = xs.reduce(math.min), right = xs.reduce(math.max);
    final top = ys.reduce(math.min), bottom = ys.reduce(math.max);
    scale = math.min(size.width * .94 / (right - left), size.height * .78 / (bottom - top));
    origin = size.center(Offset.zero) - Offset(left + right, top + bottom) * (scale / 2);

    solids = [
      for (final footprint in geometry.context)
        (
          building: null,
          faces: _block(CampusBlock(footprint: footprint, from: 0, to: _contextHeight, roof: const [])),
          depth: _depth(footprint),
        ),
      for (final building in geometry.buildings)
        (
          building: building,
          // 낮은 덩어리를 먼저 그려야 그 위의 탑이 가려지지 않는다
          faces: [
            for (final block in [...building.blocks]..sort((a, b) => a.to.compareTo(b.to))) ..._block(block),
          ],
          depth: _depth(building.blocks.first.footprint),
        ),
    ]..sort((a, b) => a.depth.compareTo(b.depth));

    anchors = [
      for (final building in geometry.buildings)
        if (building.name.isNotEmpty || building.number != null) _anchor(building, moving),
    ];
    marks = [for (final mark in geometry.marks) (mark: mark, at: project(mark.at))];
  }

  final double turn;
  late final double _cos = math.cos(turn);
  late final double _sin = math.sin(turn);
  final double _sinEl;
  final double _cosEl;
  late final double scale;
  late final Offset origin;
  late final List<MapSolid> solids;
  late final List<MapAnchor> anchors;
  late final List<({MapMark mark, Offset at})> marks;

  /// 미터 좌표로 그릴 때(땅) 캔버스에 거는 변환.
  void applyGround(Canvas canvas) {
    canvas
      ..translate(origin.dx, origin.dy)
      ..scale(scale, scale * _sinEl)
      ..rotate(-turn);
  }

  Offset project(MapPoint point, [double height = 0]) {
    final p = _rotate(point);
    return origin + Offset(p.dx, p.dy * _sinEl - height * _cosEl) * scale;
  }

  /// [reach] 안에서 번호가 가장 가까운 건물 이름.
  /// 앞 건물에 가린 번호나 뾰족한 건물의 번호는 면만 보면 다른 건물이 잡힌다.
  String? numberNear(Offset position, double reach) {
    String? nearest;
    var best = reach;
    for (final anchor in anchors) {
      final distance = (anchor.at - position).distance;
      if (anchor.building.name.isEmpty || distance > best) continue;
      nearest = anchor.building.name;
      best = distance;
    }
    return nearest;
  }

  /// 그 자리에 보이는 건물 이름. 앞에 그린 건물이 먼저다.
  String? hit(Offset position) {
    for (final solid in solids.reversed) {
      final name = solid.building?.name ?? '';
      if (name.isNotEmpty && solid.faces.any((face) => face.path.contains(position))) return name;
    }
    return null;
  }

  MapAnchor _anchor(CampusBuilding building, bool moving) {
    final footprint = building.blocks.first.footprint;
    final at = project(_centre(footprint), _height(building)), depth = _depth(footprint);
    final covered =
        !moving &&
        solids.any(
          (solid) => solid.building != building && solid.depth > depth && solid.faces.any((f) => f.path.contains(at)),
        );
    return (building: building, at: at, depth: depth, covered: covered);
  }

  /// 그림의 [position] 자리에 있는 땅. [project]를 거꾸로 한다.
  MapPoint groundAt(Offset position) {
    final p = (position - origin) / scale;
    final (x, z) = (p.dx, p.dy / _sinEl);
    return (x * _cos - z * _sin, x * _sin + z * _cos);
  }

  Offset _rotate(MapPoint point) => Offset(point.$1 * _cos + point.$2 * _sin, -point.$1 * _sin + point.$2 * _cos);

  MapPoint _centre(List<MapPoint> points) => (
    points.fold(0.0, (sum, p) => sum + p.$1) / points.length,
    points.fold(0.0, (sum, p) => sum + p.$2) / points.length,
  );

  double _depth(List<MapPoint> points) => _rotate(_centre(points)).dy;

  double _height(CampusBuilding building) => [
    for (final block in building.blocks) ...[block.to, for (final face in block.roof) ...face.map((p) => p.$3)],
  ].reduce(math.max);

  // 벽(보이는 것만, 뒤에서 앞으로), 윗면, 지붕 차례로 쌓는다
  List<MapFace> _block(CampusBlock block) {
    final points = block.footprint;
    var area = 0.0;
    for (var i = 0; i < points.length; i++) {
      final a = points[i], b = points[(i + 1) % points.length];
      area += a.$1 * b.$2 - b.$1 * a.$2;
    }
    final walls = <({MapFace face, double depth})>[];
    for (var i = 0; i < points.length && _cosEl > 0; i++) {
      final a = points[i], b = points[(i + 1) % points.length];
      // 윤곽이 도는 방향에 따라 바깥쪽이 뒤집힌다
      final side = area > 0 ? 1.0 : -1.0;
      final normal = _rotate(((b.$2 - a.$2) * side, (a.$1 - b.$1) * side));
      if (normal.dy <= 0) continue;
      walls.add((
        face: (
          path: _polygon([project(a, block.from), project(b, block.from), project(b, block.to), project(a, block.to)]),
          shade: .08 + .1 * (1 + normal.dx / normal.distance) / 2,
          outline: true,
        ),
        depth: _rotate(a).dy + _rotate(b).dy,
      ));
    }
    walls.sort((a, b) => a.depth.compareTo(b.depth));

    final roof = <({MapFace face, double depth})>[];
    for (final triangle in block.roof) {
      final [a, b, c] = triangle;
      final ux = b.$1 - a.$1, uy = b.$3 - a.$3, uz = b.$2 - a.$2;
      final vx = c.$1 - a.$1, vy = c.$3 - a.$3, vz = c.$2 - a.$2;
      final normal = _rotate((uy * vz - uz * vy, ux * vy - uy * vx));
      final up = uz * vx - ux * vz;
      if (up * _sinEl + normal.dy * _cosEl <= 0) continue;
      final length = math.sqrt(normal.distanceSquared + up * up);
      roof.add((
        face: (
          path: _polygon([for (final p in triangle) project((p.$1, p.$2), p.$3)]),
          shade: .03 + .14 * (1 + normal.dx / length) / 2,
          outline: false,
        ),
        depth: triangle.fold(0.0, (sum, p) => sum + _rotate((p.$1, p.$2)).dy * _cosEl + p.$3 * _sinEl),
      ));
    }
    roof.sort((a, b) => a.depth.compareTo(b.depth));

    return [
      for (final wall in walls) wall.face,
      (path: _polygon([for (final p in points) project(p, block.to)]), shade: 0.0, outline: true),
      for (final face in roof) face.face,
    ];
  }

  Path _polygon(List<Offset> points) => Path()..addPolygon(points, true);
}
