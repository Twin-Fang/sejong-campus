// 그래프의 자리 잡기. web/lib/knowledge.ts와 같은 고정 간격 배치다. 점과 이름의 실제 크기를 받아 겹치지 않게 놓는다.
import 'dart:math';

import 'knowledge_board.dart';

/// 나의 자리 이름.
const meId = 'me';

/// 점 가운데에서 잰 이름까지의 네 끝.
class NodeBox {
  const NodeBox(this.l, this.t, this.r, this.b);

  final double l, t, r, b;
}

// 배치를 계산하는 동안에만 자리를 옮긴다
class Spot {
  Spot(this.x, this.y);

  double x, y;
}

/// 화면 크기 [w]x[h] 안에 놓은 자리. 키는 [meId], 묶음 id, 공지 id다.
Map<String, Spot> layoutGraph(
  Shape shape, {
  required List<Hub> hubs,
  required List<String> leafIds,
  required Map<String, NodeBox> box,
  required double w,
  required double h,
}) => shape == Shape.col ? _col(hubs, leafIds, box, w, h) : _net(hubs, leafIds, box, w, h);

void _spread(Map<String, Spot> pos, Map<String, NodeBox> box, double w, double h) {
  final ids = pos.keys.toList();
  for (var pass = 0; pass < 400; pass++) {
    var moved = false;
    for (var i = 0; i < ids.length; i++) {
      for (var j = i + 1; j < ids.length; j++) {
        final a = pos[ids[i]]!, b = pos[ids[j]]!, p = box[ids[i]]!, q = box[ids[j]]!;
        final ox = min(a.x + p.r, b.x + q.r) - max(a.x + p.l, b.x + q.l);
        final oy = min(a.y + p.b, b.y + q.b) - max(a.y + p.t, b.y + q.t);
        if (ox <= 0 || oy <= 0) continue;
        moved = true;
        final share = ids[i] == meId ? 0.0 : (ids[j] == meId ? 1.0 : 0.5);
        final d = min(ox, oy) + 0.5;
        if (ox < oy) {
          final dir = a.x + (p.l + p.r) / 2 <= b.x + (q.l + q.r) / 2 ? -1 : 1;
          a.x += dir * d * share;
          b.x -= dir * d * (1 - share);
        } else {
          final dir = a.y + (p.t + p.b) / 2 <= b.y + (q.t + q.b) / 2 ? -1 : 1;
          a.y += dir * d * share;
          b.y -= dir * d * (1 - share);
        }
      }
    }
    // 앞쪽 반복에서는 화면 안에 붙들고, 뒤에서는 겹침을 푸는 것이 먼저다
    if (pass < 200) {
      for (final id in ids) {
        if (id == meId) continue;
        final p = pos[id]!, x = box[id]!;
        final cx = min(max(p.x, -x.l), w - x.r), cy = min(max(p.y, -x.t), h - x.b);
        if ((cx - p.x).abs() + (cy - p.y).abs() > 0.5) {
          p.x = cx;
          p.y = cy;
          moved = true;
        }
      }
    }
    if (!moved) break;
  }
}

/// 그물: 나를 가운데 두고 묶음은 안쪽 타원, 공지는 바깥 타원에 놓는다.
Map<String, Spot> _net(List<Hub> hubs, List<String> leafIds, Map<String, NodeBox> box, double w, double h) {
  final cx = w / 2, cy = h / 2, tall = max(h, 360.0);
  final hx = w * 0.25, hy = tall * 0.25, ox = w * 0.42, oy = tall * 0.43;
  Spot at(double rx, double ry, double deg) => Spot(cx + rx * cos(deg * pi / 180), cy + ry * sin(deg * pi / 180));
  final pos = {meId: Spot(cx, cy)};
  final seen = <String, int>{};
  for (final hub in hubs) {
    for (final id in hub.ids) {
      seen[id] = (seen[id] ?? 0) + 1;
    }
  }
  final own = [for (final hub in hubs) hub.ids.where((id) => seen[id] == 1).toList()];
  final weight = [for (final ids in own) ids.length + 1.4];
  final total = weight.fold(0.0, (a, b) => a + b);
  final angle = <String, double>{};
  var start = w < h ? -90 - (weight.isEmpty ? 0 : 180 * weight.first / total) : -180.0;
  for (var i = 0; i < hubs.length; i++) {
    final span = 360 * weight[i] / total;
    angle[hubs[i].id] = start + span / 2;
    pos[hubs[i].id] = at(hx, hy, start + span / 2);
    for (var j = 0; j < own[i].length; j++) {
      final k = own[i].length > 2 && j.isOdd ? 0.78 : 1.0;
      pos[own[i][j]] = at(ox * k, oy * k, start + span * (j + 0.5) / own[i].length);
    }
    start += span;
  }
  // 두 묶음에 걸친 공지는 두 각의 가운데에 둔다. 마주 보면 가운데 각이 없으니 아래로 내린다
  for (final id in leafIds.where((id) => !pos.containsKey(id)).toList()) {
    var x = 0.0, y = 0.0;
    for (final hub in hubs.where((hub) => hub.ids.contains(id))) {
      x += cos(angle[hub.id]! * pi / 180);
      y += sin(angle[hub.id]! * pi / 180);
    }
    pos[id] = at(ox * 0.72, oy * 0.9, sqrt(x * x + y * y) < 0.2 ? 90 : atan2(y, x) * 180 / pi);
  }
  _spread(pos, box, w, h);
  return pos;
}

/// 갈래: 나 → 묶음 → 공지 세 줄. 가로는 가장 긴 이름에 맞추고 세로는 위에서부터 겹치지 않게 쌓는다.
Map<String, Spot> _col(List<Hub> hubs, List<String> leafIds, Map<String, NodeBox> box, double w, double h) {
  final half = hubs.fold(30.0, (v, hub) => max(v, box[hub.id]!.r));
  final label = leafIds.fold(20.0, (v, id) => max(v, box[id]!.r));
  final extra = max(0.0, min(180.0, (w - (58 + half * 2 + 8 + label)) / 2));
  const meX = 30.0;
  final hubX = meX + 28 + half + extra, leafX = hubX + half + 8 + extra;
  // 글자를 크게 쓰는 기기에서는 이름 높이만큼 줄을 벌린다
  final tallest = leafIds.fold(0.0, (v, id) => max(v, box[id]!.b - box[id]!.t));
  final row = max(max(26.0, min(44.0, h / max(leafIds.length, 1))), tallest);
  // 묶음 순서대로 공지를 놓아야 선이 엇갈리지 않는다
  final ordered = {for (final hub in hubs) ...hub.ids, ...leafIds}.where(leafIds.toSet().contains).toList();
  final pos = {for (var i = 0; i < ordered.length; i++) ordered[i]: Spot(leafX, i * row)};
  final wanted = [
    for (var i = 0; i < hubs.length; i++)
      (
        id: hubs[i].id,
        y: hubs[i].ids.isEmpty ? i * 96.0 : hubs[i].ids.fold(0.0, (a, id) => a + pos[id]!.y) / hubs[i].ids.length,
      ),
  ]..sort((a, b) => a.y.compareTo(b.y));
  String? prev;
  for (final hub in wanted) {
    final floor = prev == null ? hub.y : pos[prev]!.y + box[prev]!.b - box[hub.id]!.t;
    pos[hub.id] = Spot(hubX, max(hub.y, floor));
    prev = hub.id;
  }
  pos[meId] = Spot(meX, hubs.fold(0.0, (a, hub) => a + pos[hub.id]!.y) / max(hubs.length, 1));
  final top = pos.keys.fold(double.infinity, (v, id) => min(v, pos[id]!.y + box[id]!.t));
  final bottom = pos.keys.fold(double.negativeInfinity, (v, id) => max(v, pos[id]!.y + box[id]!.b));
  final dx = max(0.0, (w - (leafX + label)) / 2);
  // 화면보다 길면 위에서부터 보이고 끌어서 내려 본다
  final dy = -top + max(0.0, (h - (bottom - top)) / 2);
  for (final spot in pos.values) {
    spot.x += dx;
    spot.y += dy;
  }
  return pos;
}
