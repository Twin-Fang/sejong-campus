import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../notice/presentation/widgets/category_icon.dart';
import '../../domain/entities/knowledge.dart';
import '../../domain/entities/knowledge_board.dart';
import '../../domain/entities/knowledge_layout.dart';
import '../providers/knowledge_provider.dart';

const _meRadius = 28.0, _hubRadius = 23.0, _leafRadius = 7.0, _pad = 4.0;
const _sideGap = 16.0; // 그림이 화면 양 끝에 붙지 않게 비우는 폭

const _panRoom = 160.0; // 그림 밖으로 끌 수 있는 거리

/// 내 브레인 그래프. 끌어 옮기고 두 손가락으로 키운다.
class KnowledgeGraph extends StatelessWidget {
  const KnowledgeGraph({
    super.key,
    required this.shape,
    required this.board,
    required this.selected,
    required this.onPick,
  });

  final Shape shape;
  final KnowledgeBoard board;
  final String? selected;

  /// 빈 곳을 누르면 null이다.
  final ValueChanged<String?> onPick;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final scaler = MediaQuery.textScalerOf(context);
    final base = DefaultTextStyle.of(context).style;
    _Label label(String text, double size, FontWeight weight, Color color, {bool halo = true}) => _Label(
      text,
      base.copyWith(fontSize: size, fontWeight: weight, color: color, height: 1.2),
      scaler,
      halo ? colors.bgBasement : null,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth, h = constraints.maxHeight;
        final ids = {for (final hub in board.hubs) ...hub.ids};
        // 묶이지 않는 공지(마감된 것 등)는 그 기준에서 빼고 그린다
        final leaves = board.knowledge.notices.where((n) => ids.contains(n.id)).toList();
        final short = shape == Shape.net && h < 460;
        final hubs = [
          for (final hub in board.hubs)
            _HubNode(
              hub,
              label(hub.label, 14, AppFont.bold, colors.fgNeutral),
              short || hub.sub == null ? null : label(hub.sub!, 12, AppFont.semibold, colors.fgMuted),
            ),
        ];
        final nodes = [
          for (final notice in leaves)
            _LeafNode(
              notice,
              label(notice.short, 13, AppFont.semibold, notice.id == selected ? colors.fgNeutral : colors.fgMuted),
              saved: board.saved(notice),
              due: board.due(notice),
              closed: board.closed(notice),
              fresh: board.knowledge.isFresh(notice),
              // 그물에서는 이름이 겹쳐서 고른 것만 보인다
              beside: shape == Shape.col,
              named: shape == Shape.col || notice.id == selected,
            ),
        ];
        final box = {
          meId: const NodeBox(-_meRadius - _pad, -_meRadius - _pad, _meRadius + _pad, _meRadius + _pad),
          for (final hub in hubs) hub.hub.id: hub.box,
          for (final node in nodes) node.notice.id: node.box,
        };
        final spots = layoutGraph(
          shape,
          hubs: board.hubs,
          leafIds: [for (final notice in leaves) notice.id],
          box: box,
          w: w - _sideGap * 2,
          h: h,
        );

        // 화면 밖으로 밀려난 점까지 끌어서 볼 수 있게 그림판을 넓힌다
        var left = -_sideGap, top = 0.0, right = w - _sideGap, bottom = h;
        for (final MapEntry(key: id, value: spot) in spots.entries) {
          left = min(left, spot.x + box[id]!.l - _sideGap);
          top = min(top, spot.y + box[id]!.t);
          right = max(right, spot.x + box[id]!.r + _sideGap);
          bottom = max(bottom, spot.y + box[id]!.b);
        }
        final at = {for (final entry in spots.entries) entry.key: Offset(entry.value.x - left, entry.value.y - top)};
        final size = Size(right - left, bottom - top);

        final near = <String>{};
        if (selected != null) {
          for (final hub in board.hubs) {
            if (hub.id != selected && !hub.ids.contains(selected)) continue;
            near.addAll([meId, hub.id, selected!, if (hub.id == selected) ...hub.ids]);
          }
        }

        final painter = _GraphPainter(
          shape: shape,
          hubs: hubs,
          leaves: nodes,
          me: label('나', 16, AppFont.extraBold, colors.bgDefault, halo: false),
          at: at,
          near: near,
          selected: selected,
          colors: colors,
          onPick: onPick,
        );

        return InteractiveViewer(
          // 보는 기준이나 모양이 바뀌면 끌어 옮긴 자리를 되돌린다
          key: ValueKey('${shape.name}:${board.hubs.map((h) => h.id).join()}'),
          constrained: false,
          minScale: 0.6,
          maxScale: 2.2,
          boundaryMargin: const EdgeInsets.all(_panRoom),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            // 점마다 따로 알리므로 그림판 전체의 누르기는 읽지 않게 한다
            excludeFromSemantics: true,
            onTapUp: (details) => onPick(painter.nodeAt(details.localPosition)),
            child: SizedBox.fromSize(
              size: size,
              // 끌어 옮기는 동안에는 다시 그리지 않고 그려 둔 것을 옮긴다
              child: RepaintBoundary(
                child: Stack(
                  children: [
                    Positioned.fill(child: CustomPaint(painter: painter)),
                    for (final node in hubs)
                      Positioned(
                        left: at[node.hub.id]!.dx - 13,
                        top: at[node.hub.id]!.dy - 13,
                        child: IgnorePointer(
                          child: Opacity(
                            opacity: painter.opacity(node.hub.id),
                            child: LineIcon(
                              node.hub.category?.iconPath ?? node.hub.iconPath!,
                              size: 26,
                              color: node.hub.on ? colors.fgBrand : colors.fgSubtle,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 점 아래나 옆에 적는 이름. [halo]가 있으면 선이 지나가도 읽히게 바탕색 테두리를 두른다.
class _Label {
  _Label(String text, TextStyle style, TextScaler scaler, Color? halo)
    : _fill = _paint(text, style, scaler),
      _halo = halo == null
          ? null
          : _paint(
              text,
              TextStyle(
                fontFamily: style.fontFamily,
                fontSize: style.fontSize,
                fontWeight: style.fontWeight,
                height: style.height,
                letterSpacing: style.letterSpacing,
                foreground: Paint()
                  ..style = PaintingStyle.stroke
                  ..strokeWidth = 5
                  ..strokeJoin = StrokeJoin.round
                  ..color = halo,
              ),
              scaler,
            );

  final TextPainter _fill;
  final TextPainter? _halo;

  static TextPainter _paint(String text, TextStyle style, TextScaler scaler) => TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textScaler: scaler,
  )..layout();

  /// 점 가운데에서 잰 자리. [baseline]은 글자 밑선, [x]는 가운데(null이면) 또는 왼쪽 끝이다.
  Rect rect(double baseline, [double? x]) =>
      Offset(x ?? -_fill.width / 2, baseline - _fill.computeDistanceToActualBaseline(TextBaseline.alphabetic)) &
      _fill.size;

  void paint(Canvas canvas, Offset topLeft) {
    _halo?.paint(canvas, topLeft);
    _fill.paint(canvas, topLeft);
  }
}

class _HubNode {
  _HubNode(this.hub, this.name, this.sub) : nameRect = name.rect(42), subRect = sub?.rect(58);

  final Hub hub;
  final _Label name;
  final _Label? sub;
  final Rect nameRect;
  final Rect? subRect;

  /// 점과 이름을 모두 담는 자리.
  Rect get area {
    var area = Rect.fromCircle(center: Offset.zero, radius: _hubRadius).expandToInclude(nameRect);
    if (subRect case final sub?) area = area.expandToInclude(sub);
    return area;
  }

  NodeBox get box => NodeBox(area.left - _pad, area.top - _pad, area.right + _pad, area.bottom + _pad);
}

class _LeafNode {
  _LeafNode(
    this.notice,
    this.name, {
    required this.saved,
    required this.due,
    required this.closed,
    required this.fresh,
    required bool beside,
    required this.named,
  }) : nameRect = beside ? name.rect(5, 18) : name.rect(27),
       _beside = beside;

  final KnowledgeNotice notice;
  final _Label name;
  final Rect nameRect;
  final bool saved;
  final String due;
  final bool closed;
  final bool fresh;
  final bool named;
  final bool _beside;

  Rect get area {
    final dot = Rect.fromCircle(center: Offset.zero, radius: _leafRadius);
    return named ? dot.expandToInclude(nameRect) : dot;
  }

  // 그물에서 고른 이름은 자리를 밀지 않고 위에 얹는다
  NodeBox get box {
    final held = _beside ? area : Rect.fromCircle(center: Offset.zero, radius: _leafRadius);
    return NodeBox(held.left - _pad, held.top - _pad, held.right + _pad, held.bottom + _pad);
  }
}

class _GraphPainter extends CustomPainter {
  _GraphPainter({
    required this.shape,
    required this.hubs,
    required this.leaves,
    required this.me,
    required this.at,
    required this.near,
    required this.selected,
    required this.colors,
    required this.onPick,
  });

  final Shape shape;
  final List<_HubNode> hubs;
  final List<_LeafNode> leaves;
  final _Label me;
  final Map<String, Offset> at;
  final Set<String> near;
  final String? selected;
  final AppColors colors;
  final ValueChanged<String?> onPick;

  /// 고른 점과 이어지지 않은 것은 흐리게 그린다.
  double opacity(String id) => near.isEmpty || near.contains(id) ? 1 : 0.18;

  /// 누른 자리의 묶음이나 공지. 없으면 null.
  String? nodeAt(Offset point) {
    String? found;
    var best = double.infinity;
    void consider(String id, double radius, Rect area) {
      final from = point - at[id]!;
      final distance = from.distance;
      if ((distance <= radius || area.contains(from)) && distance < best) {
        best = distance;
        found = id;
      }
    }

    for (final node in hubs) {
      consider(node.hub.id, 36, node.area);
    }
    for (final node in leaves) {
      consider(node.notice.id, 20, node.area);
    }
    return found;
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final node in hubs) {
      _edge(canvas, meId, node.hub.id, dash: node.hub.dash);
    }
    for (final node in hubs) {
      for (final id in node.hub.ids) {
        _edge(canvas, node.hub.id, id);
      }
    }
    for (final node in hubs) {
      _faded(canvas, node.hub.id, () => _hub(canvas, node));
    }
    for (final node in leaves) {
      _faded(canvas, node.notice.id, () => _leaf(canvas, node));
    }
    final center = at[meId]!;
    canvas.drawCircle(center, _meRadius, Paint()..color = colors.fgNeutral);
    final rect = me.rect(6);
    me.paint(canvas, center + rect.topLeft);
  }

  void _faded(Canvas canvas, String id, VoidCallback draw) {
    final alpha = opacity(id);
    if (alpha < 1) canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, alpha));
    draw();
    if (alpha < 1) canvas.restore();
  }

  void _edge(Canvas canvas, String from, String to, {bool dash = false}) {
    final a = at[from]!, b = at[to]!;
    final lit = near.contains(from) && near.contains(to) && (from == selected || to == selected || from == meId);
    final color = lit ? colors.fgBrand : colors.strokeWeak;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = lit ? 2 : 1.5
      ..color = near.isEmpty || lit ? color : color.withValues(alpha: color.a * 0.18);
    final mid = (a.dx + b.dx) / 2;
    final path = Path()..moveTo(a.dx, a.dy);
    if (shape == Shape.col) {
      path.cubicTo(mid, a.dy, mid, b.dy, b.dx, b.dy);
    } else {
      path.lineTo(b.dx, b.dy);
    }
    canvas.drawPath(dash ? _dashed(path, 3, 5) : path, paint);
  }

  static Path _dashed(Path path, double on, double off) {
    final dashed = Path();
    for (final metric in path.computeMetrics()) {
      for (var start = 0.0; start < metric.length; start += on + off) {
        dashed.addPath(metric.extractPath(start, start + on), Offset.zero);
      }
    }
    return dashed;
  }

  void _hub(Canvas canvas, _HubNode node) {
    final center = at[node.hub.id]!;
    final picked = node.hub.id == selected;
    final radius = picked ? _hubRadius * 1.12 : _hubRadius;
    canvas.drawCircle(center, radius, Paint()..color = colors.bgDefault);
    final ring = Path()..addOval(Rect.fromCircle(center: center, radius: radius));
    canvas.drawPath(
      node.hub.dash && !picked ? _dashed(ring, 4, 4) : ring,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = picked ? colors.fgNeutral : (node.hub.dash ? colors.fgBrand : colors.strokeWeak),
    );
    node.name.paint(canvas, center + node.nameRect.topLeft);
    node.sub?.paint(canvas, center + node.subRect!.topLeft);
  }

  void _leaf(Canvas canvas, _LeafNode node) {
    final center = at[node.notice.id]!;
    final radius = node.notice.id == selected ? _leafRadius * 1.6 : _leafRadius;
    if (node.fresh && !node.closed) {
      canvas.drawCircle(
        center,
        12,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = colors.fgBrand.withValues(alpha: 0.4),
      );
    }
    final fill = node.closed ? colors.strokeWeak : (node.saved ? colors.fgBrand : colors.bgDefault);
    final line = node.closed ? colors.strokeWeak : (node.saved ? colors.fgBrand : colors.fgSubtle);
    canvas.drawCircle(center, radius, Paint()..color = colors.bgBasement);
    canvas.drawCircle(center, radius, Paint()..color = fill);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = line,
    );
    if (node.named) node.name.paint(canvas, center + node.nameRect.topLeft);
  }

  @override
  SemanticsBuilderCallback get semanticsBuilder => (size) {
    CustomPainterSemantics node(String id, String label) => CustomPainterSemantics(
      key: ValueKey(id),
      rect: Rect.fromCircle(center: at[id]!, radius: 20),
      properties: SemanticsProperties(
        label: label,
        button: true,
        selected: id == selected,
        textDirection: TextDirection.ltr,
        onTap: () => onPick(id),
      ),
    );
    return [
      for (final hub in hubs) node(hub.hub.id, '${hub.hub.label} ${hub.hub.ids.length}건'),
      for (final leaf in leaves)
        node(leaf.notice.id, '${leaf.notice.short}, ${leaf.saved ? '저장한 공지' : '열어 본 공지'}, ${leaf.due}'),
    ];
  };

  @override
  bool shouldRepaint(_GraphPainter old) => true;

  @override
  bool shouldRebuildSemantics(_GraphPainter old) => true;
}
