import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../domain/entities/campus_geometry.dart';
import 'label_painter.dart';
import 'map_colors.dart';
import 'map_painter.dart';
import 'map_scene.dart';

const _maxZoom = 5.0;
const _buttonZoom = 1.5; // 버튼이나 두 번 누르기로 한 번에 확대하는 만큼
const _pickedZoom = 1.8; // 건물을 고르면 적어도 이만큼 다가간다
const _pickedTop = .24; // 고른 건물을 시트에 가리지 않게 두는 높이
const _reach = 14.0; // 번호를 누른 것으로 보는 화면 거리
const _doubleTapReach = 40.0;
const _twistStart = .12; // 확대하다 지도가 돌지 않게 이만큼(라디안) 비틀어야 돌기 시작한다
const _flingSeconds = .18; // 손을 뗀 뒤 이만큼의 시간만큼 더 미끄러진다
const _controlWidth = 44.0;

const _northPath = 'M12 3l5 16-5-3.5L7 19z';

/// 지도를 보는 자리. [offset]과 [zoom]은 그림을 옮기고 키우는 값이다.
typedef _Camera = ({double turn, double elevation, double zoom, Offset offset});

/// 끌어서 옮기고, 두 손가락으로 확대하고 돌리는 캠퍼스 지도.
class CampusView extends StatefulWidget {
  const CampusView({
    super.key,
    required this.geometry,
    required this.live,
    required this.selected,
    required this.focus,
    required this.onPick,
  });

  final CampusGeometry geometry;

  /// 지금 행사가 열리는 건물.
  final Set<String> live;
  final Set<String> selected;

  /// 고른 건물. 바뀌면 그 건물로 다가간다.
  final String? focus;
  final ValueChanged<String> onPick;

  @override
  State<CampusView> createState() => _CampusViewState();
}

class _CampusViewState extends State<CampusView> with SingleTickerProviderStateMixin {
  final _transform = TransformationController();
  late final _move = AnimationController(vsync: this)..addListener(_onMove);
  late _Camera _from, _to;
  Curve _curve = AppMotion.standard;

  double _turn = defaultTurn;
  double _elevation = tiltedElevation;
  bool _flat = false;
  bool _twisting = false; // 손가락으로 돌리는 중
  Size _size = Size.zero;
  late MapScene _scene;

  // 두 손가락 동작이 시작된 순간의 값
  late double _startZoom, _startTurn;
  double? _twistOffset;
  late MapPoint _grabbed;

  ({Offset at, Duration time})? _lastTap;
  final _clock = Stopwatch()..start();

  double get _zoom => _transform.value.getMaxScaleOnAxis();
  Offset get _offset => Offset(_transform.value.storage[12], _transform.value.storage[13]);
  double get _restElevation => _flat ? flatElevation : tiltedElevation;
  _Camera get _camera => (turn: _turn, elevation: _elevation, zoom: _zoom, offset: _offset);

  @override
  void didUpdateWidget(CampusView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final focus = widget.focus;
    if (focus != null && focus != oldWidget.focus) _goTo(focus);
  }

  @override
  void dispose() {
    _move.dispose();
    _transform.dispose();
    super.dispose();
  }

  MapScene _sceneAt(double turn, double elevation, {bool moving = false}) =>
      MapScene(widget.geometry, _size, turn: turn, elevation: elevation, moving: moving);

  // 화면 가운데에는 늘 지도의 한 곳이 오게 해서, 끌다가 지도를 잃어버리지 않게 한다
  void _place(double zoom, Offset offset) {
    double keep(double value, double length) => value.clamp(length * (.5 - zoom), length * .5);
    _transform.value = Matrix4.identity()
      ..translateByDouble(keep(offset.dx, _size.width), keep(offset.dy, _size.height), 0, 1)
      ..scaleByDouble(zoom, zoom, zoom, 1);
  }

  void _animateTo(_Camera camera, {Duration duration = AppMotion.slow, Curve curve = AppMotion.standard}) {
    _from = _camera;
    _to = camera;
    _curve = curve;
    _move
      ..duration = AppMotion.of(context, duration)
      ..forward(from: 0);
  }

  void _onMove() {
    final t = _curve.transform(_move.value);
    double mix(double a, double b) => _move.isCompleted ? b : a + (b - a) * t;
    final turn = mix(_from.turn, _to.turn), elevation = mix(_from.elevation, _to.elevation);
    if (turn != _turn || elevation != _elevation || _move.isCompleted) {
      setState(() {
        _turn = turn;
        _elevation = elevation;
      });
    }
    _place(mix(_from.zoom, _to.zoom), Offset.lerp(_from.offset, _to.offset, _move.isCompleted ? 1 : t)!);
  }

  void _zoomAt(Offset point, double factor) {
    final from = _zoom, to = (from * factor).clamp(1.0, _maxZoom);
    _animateTo((
      turn: _turn,
      elevation: _restElevation,
      zoom: to,
      offset: point - (point - _offset) * (to / from),
    ), duration: AppMotion.normal);
  }

  void _setFlat(bool flat) {
    setState(() => _flat = flat);
    _animateTo((turn: _turn, elevation: _restElevation, zoom: _zoom, offset: _offset));
  }

  void _zoomButton(double by) {
    AppHaptics.light();
    _zoomAt(_size.center(Offset.zero), by);
  }

  void _reset() {
    AppHaptics.light();
    // 여러 바퀴 돌렸어도 가까운 쪽으로 돌아온다
    final back = (_turn - defaultTurn + math.pi) % (2 * math.pi) - math.pi;
    _turn = defaultTurn + back;
    _animateTo((turn: defaultTurn, elevation: _restElevation, zoom: 1, offset: Offset.zero));
  }

  void _goTo(String name) {
    if (_size.isEmpty) return;
    final at = _sceneAt(
      _turn,
      _restElevation,
      moving: true,
    ).anchors.where((a) => a.building.name == name).firstOrNull?.at;
    if (at == null) return;
    final zoom = math.max(_zoom, _pickedZoom);
    _animateTo((
      turn: _turn,
      elevation: _restElevation,
      zoom: zoom,
      offset: Offset(_size.width / 2, _size.height * _pickedTop) - at * zoom,
    ));
  }

  void _onScaleStart(ScaleStartDetails details) {
    _move.stop();
    // 2D와 3D가 바뀌는 도중에 잡아도 어중간한 각도로 남지 않게 한다
    setState(() => _elevation = _restElevation);
    _scene = _sceneAt(_turn, _elevation, moving: true);
    _startZoom = _zoom;
    _startTurn = _turn;
    _twistOffset = null;
    _grabbed = _scene.groundAt((details.localFocalPoint - _offset) / _zoom);
  }

  // 처음 짚은 땅이 늘 손가락 아래에 있게 한다
  void _onScaleUpdate(ScaleUpdateDetails details) {
    final zoom = (_startZoom * details.scale).clamp(1.0, _maxZoom);
    if (_twistOffset == null && details.rotation.abs() > _twistStart) _twistOffset = details.rotation;
    var scene = _scene;
    if (_twistOffset case final twist?) {
      final turn = _startTurn - (details.rotation - twist);
      scene = _sceneAt(turn, _elevation, moving: true);
      setState(() {
        _turn = turn;
        _twisting = true;
      });
    }
    _place(zoom, details.localFocalPoint - scene.project(_grabbed) * zoom);
  }

  void _onScaleEnd(ScaleEndDetails details) {
    if (_twisting) setState(() => _twisting = false);
    final speed = details.velocity.pixelsPerSecond;
    if (details.pointerCount > 0 || speed.distance < kMinFlingVelocity) return;
    _animateTo((
      turn: _turn,
      elevation: _restElevation,
      zoom: _zoom,
      offset: _offset + speed * _flingSeconds,
    ), curve: Curves.easeOutCubic);
  }

  void _onTapUp(TapUpDetails details) {
    final screen = details.localPosition, at = (screen - _offset) / _zoom;
    final name = _scene.numberNear(at, _reach / _zoom) ?? _scene.hit(at);
    if (name != null) {
      _lastTap = null;
      AppHaptics.light();
      widget.onPick(name);
      return;
    }
    // 두 번 누르기를 기다리느라 건물이 늦게 열리지 않게, 빈 곳을 누른 때만 직접 센다
    final last = _lastTap, now = _clock.elapsed;
    final twice =
        last != null && now - last.time < AppMotion.doubleTap && (last.at - screen).distance < _doubleTapReach;
    _lastTap = twice ? null : (at: screen, time: now);
    if (twice) _zoomAt(screen, _buttonZoom);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _size = constraints.biggest;
        _scene = _sceneAt(_turn, _elevation, moving: _twisting || _move.isAnimating);
        return Stack(
          children: [
            Semantics(
              label: '세종대 캠퍼스 지도. 건물별 행사와 공지는 오늘의 캠퍼스 목록에서도 볼 수 있어요.',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                // 화면 낭독기로는 건물을 고를 수 없어 목록으로 닿게 둔다
                excludeFromSemantics: true,
                onScaleStart: _onScaleStart,
                onScaleUpdate: _onScaleUpdate,
                onScaleEnd: _onScaleEnd,
                onTapUp: _onTapUp,
                child: ClipRect(
                  child: ValueListenableBuilder(
                    valueListenable: _transform,
                    builder: (_, transform, child) => Transform(transform: transform, child: child),
                    // 끌 때마다 지도 전체를 다시 그리지 않게 한다
                    child: RepaintBoundary(
                      child: CustomPaint(
                        size: _size,
                        painter: MapPainter(
                          geometry: widget.geometry,
                          scene: _scene,
                          live: widget.live,
                          selected: widget.selected,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            IgnorePointer(
              child: ClipRect(
                child: CustomPaint(
                  size: _size,
                  painter: LabelPainter(
                    transform: _transform,
                    scene: _scene,
                    textScaler: MediaQuery.textScalerOf(context),
                    live: widget.live,
                    selected: widget.selected,
                  ),
                ),
              ),
            ),
            Positioned(
              top: AppSpace.s8,
              right: AppSpace.s12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: AppSpace.s8,
                children: [
                  _ControlGroup(
                    children: [
                      // 누르면 바뀔 모습을 적는다
                      _Control(
                        tooltip: _flat ? '입체로 보기' : '평면으로 보기',
                        onTap: () {
                          AppHaptics.select();
                          _setFlat(!_flat);
                        },
                        child: Text(_flat ? '3D' : '2D', style: const TextStyle(fontSize: AppFont.s15)),
                      ),
                    ],
                  ),
                  _ControlGroup(
                    children: [
                      _Control(tooltip: '확대', onTap: () => _zoomButton(_buttonZoom), child: const Text('+')),
                      _Control(tooltip: '축소', onTap: () => _zoomButton(1 / _buttonZoom), child: const Text('−')),
                    ],
                  ),
                  _ControlGroup(
                    children: [
                      _Control(
                        tooltip: '처음 시점으로',
                        onTap: _reset,
                        // 바늘은 늘 북쪽을 가리킨다
                        child: Transform.rotate(
                          angle: -_turn,
                          child: LineIcon(_northPath, color: MapColors.live),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ControlGroup extends StatelessWidget {
  const _ControlGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.bgFloating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.r3),
        side: BorderSide(color: colors.strokeWeak),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}

class _Control extends StatelessWidget {
  const _Control({required this.tooltip, required this.onTap, required this.child});

  final String tooltip;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      constraints: const BoxConstraints.tightFor(width: _controlWidth, height: _controlWidth),
      icon: DefaultTextStyle.merge(
        style: Theme.of(context).textTheme.titleLarge?.copyWith(color: context.colors.fgMuted),
        child: child,
      ),
    );
  }
}
