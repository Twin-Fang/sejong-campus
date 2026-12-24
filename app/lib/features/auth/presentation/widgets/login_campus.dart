import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/campus_motion.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../campus_map/domain/entities/campus_geometry.dart';
import '../../../campus_map/presentation/providers/campus_providers.dart';
import '../../../campus_map/presentation/widgets/map_colors.dart';
import '../../../campus_map/presentation/widgets/map_painter.dart';
import '../../../campus_map/presentation/widgets/map_scene.dart';
import '../../../notice/domain/entities/notice_category.dart';
import '../../../notice/presentation/widgets/category_icon.dart';

const _meRadius = 30.0;
const _hubRadius = 20.0;
const _meTop = .17; // 화면 높이에서 '나'의 자리
const _hubDrop = 80.0; // '나'에서 양 끝 아이콘까지 내려오는 거리
const _hubArch = 34.0; // 가운데 아이콘이 더 내려오는 거리
const _hubSpread = .4; // 화면 폭에서 양 끝 아이콘까지의 거리

/// 빛나는 건물과, 거기서 올라와 '나'에게 이어지는 관심 분야.
const _links = {
  '광개토관': NoticeCategory.contest,
  '동천관 학술정보원': NoticeCategory.academic,
  '대양AI센터': NoticeCategory.research,
  '학생회관': NoticeCategory.club,
  '집현관': NoticeCategory.scholarship,
  '세종관': NoticeCategory.exchange,
};

/// 캠퍼스가 천천히 돌고, 건물에서 올라온 선이 '나'에게 이어지는 그림. 어두운 화면에서는 밤 캠퍼스다.
class LoginCampus extends ConsumerStatefulWidget {
  const LoginCampus({super.key});

  @override
  ConsumerState<LoginCampus> createState() => _LoginCampusState();
}

class _LoginCampusState extends ConsumerState<LoginCampus> with SingleTickerProviderStateMixin {
  final _seconds = ValueNotifier(0.0);
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;

  void _tick(Duration elapsed) {
    // 다른 화면에 갔다 오면 간격이 벌어져 그림이 튀므로 잘라 낸다
    final step = elapsed - _last;
    _last = elapsed;
    // 지도 자료를 다 읽은 뒤부터 움직여야 선이 올라오는 모습을 놓치지 않는다
    if (!ref.read(campusGeometryProvider).hasValue) return;
    _seconds.value += (step < AppMotion.frameMost ? step : AppMotion.frameMost).inMicroseconds / 1e6;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _ticker.stop();
      _seconds.value = CampusMotion.still;
    } else if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _seconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final geometry = ref.watch(campusGeometryProvider).value;
    if (geometry == null) return const SizedBox.expand();
    final colors = context.colors;
    final stage = _Stage(geometry, _seconds);
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _CampusPainter(stage, MapColors.of(context)),
          child: Flow(
            delegate: _HubDelegate(stage),
            children: [
              for (final category in _links.values)
                CircleAvatar(
                  radius: _hubRadius,
                  backgroundColor: colors.bgFloating,
                  child: LineIcon(category.iconPath, color: colors.fgBrand),
                ),
              CircleAvatar(
                radius: _meRadius,
                backgroundColor: colors.fgNeutral,
                child: Text(
                  '나',
                  textScaler: TextScaler.noScaling,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(color: colors.bgDefault),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 아이콘 하나가 올라오는 건물, 지금 자리, 떠오른 정도, 선이 '나'에게 닿은 정도.
typedef _Hub = ({Offset from, Offset at, double lift, double join});

/// 땅과 아이콘이 같은 때의 같은 자리를 그리게, 한 장면을 한 번만 셈한다.
class _Stage {
  _Stage(this.geometry, this.seconds);

  final CampusGeometry geometry;
  final ValueNotifier<double> seconds;
  (double, Size)? _key;
  late MapScene scene;
  late Offset me;

  /// [_links]와 같은 순서.
  late List<_Hub> hubs;

  void prepare(Size size) {
    final now = seconds.value;
    if (_key == (now, size)) return;
    _key = (now, size);
    scene = MapScene(
      geometry,
      size,
      turn: defaultTurn + math.sin(now * CampusMotion.swaySpeed) * CampusMotion.sway,
      elevation: tiltedElevation,
      moving: true,
    );
    me = Offset(size.width / 2, size.height * _meTop);
    final roofs = {for (final anchor in scene.anchors) anchor.building.name: anchor.at};
    final from = [for (final name in _links.keys) roofs[name]!];
    // 선이 엇갈리지 않게 건물이 놓인 차례대로 왼쪽부터 늘어놓는다. 돌아도 자리가 바뀌지 않게 처음 방향으로 잰다
    final c = math.cos(defaultTurn), s = math.sin(defaultTurn);
    final places = {
      for (final building in geometry.buildings)
        if (_links.containsKey(building.name))
          building.name:
              building.blocks.first.footprint.fold(0.0, (sum, p) => sum + p.$1 * c + p.$2 * s) /
              building.blocks.first.footprint.length,
    };
    final order = [..._links.keys]..sort((a, b) => places[a]!.compareTo(places[b]!));
    hubs = [
      for (final (index, name) in _links.keys.indexed)
        _hub(from[index], order.indexOf(name), order.length, now, size.width),
    ];
  }

  _Hub _hub(Offset from, int place, int count, double now, double width) {
    final side = (place + .5) / count * 2 - 1;
    final begin = CampusMotion.start + place * CampusMotion.gap;
    final lift = CampusMotion.part(now, begin, CampusMotion.lift);
    final home =
        me +
        Offset(
          side * width * _hubSpread,
          _hubDrop + (1 - side * side) * _hubArch + math.sin(now * CampusMotion.bobSpeed + place) * CampusMotion.bob,
        );
    return (
      from: from,
      at: Offset.lerp(from, home, lift)!,
      lift: lift,
      join: CampusMotion.part(now, begin + CampusMotion.joinAfter, CampusMotion.join),
    );
  }
}

class _CampusPainter extends CustomPainter {
  _CampusPainter(this.stage, this.colors) : super(repaint: stage.seconds);

  final _Stage stage;
  final MapColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    stage.prepare(size);
    MapPainter(
      geometry: stage.geometry,
      scene: stage.scene,
      colors: colors,
      live: _links.keys.toSet(),
      selected: const {},
    ).paint(canvas, size);

    final now = stage.seconds.value;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..color = colors.live;
    final dot = Paint()..color = colors.live;
    for (final (index, hub) in stage.hubs.indexed) {
      if (hub.lift == 0) continue;
      final middle = (hub.from.dy + hub.at.dy) / 2;
      final stem = Path()
        ..moveTo(hub.from.dx, hub.from.dy)
        ..cubicTo(hub.from.dx, middle, hub.at.dx, middle, hub.at.dx, hub.at.dy);
      canvas
        ..drawPath(stem, line)
        ..drawLine(hub.at, Offset.lerp(hub.at, stage.me, hub.join)!, line);
      if (now > CampusMotion.flowAfter) {
        final along = (now * CampusMotion.flowSpeed + index * .21) % 1;
        canvas.drawCircle(Offset.lerp(hub.at, stage.me, along)!, 2.6, dot);
      }
    }
  }

  @override
  bool shouldRepaint(_CampusPainter old) => true;
}

class _HubDelegate extends FlowDelegate {
  _HubDelegate(this.stage) : super(repaint: stage.seconds);

  final _Stage stage;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      BoxConstraints.tight(Size.fromRadius(i < _links.length ? _hubRadius : _meRadius));

  @override
  void paintChildren(FlowPaintingContext context) {
    stage.prepare(context.size);
    void place(int i, Offset at, double radius, double scale) => context.paintChild(
      i,
      transform: Matrix4.translationValues(at.dx - radius * scale, at.dy - radius * scale, 0)
        ..scaleByDouble(scale, scale, 1, 1),
    );
    for (final (index, hub) in stage.hubs.indexed) {
      place(index, hub.at, _hubRadius, hub.lift);
    }
    place(
      _links.length,
      stage.me,
      _meRadius,
      CampusMotion.part(stage.seconds.value, CampusMotion.start, CampusMotion.me),
    );
  }

  @override
  bool shouldRepaint(_HubDelegate old) => true;
}
