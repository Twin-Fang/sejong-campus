import 'package:flutter/material.dart';

import '../../../../core/theme/app_radius.dart';
import '../../domain/entities/campus_geometry.dart';
import 'label_painter.dart';
import 'map_colors.dart';
import 'map_painter.dart';
import 'map_scene.dart';

const _maxZoom = 5.0;
const _numberReach = 14.0; // 번호를 누른 것으로 보는 화면 거리

/// 끌어서 옮기고 두 손가락이나 버튼으로 확대하는 캠퍼스 지도.
class CampusView extends StatefulWidget {
  const CampusView({
    super.key,
    required this.geometry,
    required this.live,
    required this.selected,
    required this.onPick,
  });

  final CampusGeometry geometry;

  /// 지금 행사가 열리는 건물.
  final Set<String> live;
  final Set<String> selected;
  final ValueChanged<String> onPick;

  @override
  State<CampusView> createState() => _CampusViewState();
}

class _CampusViewState extends State<CampusView> {
  final _transform = TransformationController();
  bool _flat = false;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  // 화면 가운데를 그대로 두고 확대한다. 지도 밖이 보이지 않게 옮긴 거리를 다시 맞춘다
  void _zoom(double factor, Size size) {
    final matrix = _transform.value;
    final from = matrix.getMaxScaleOnAxis();
    final to = (from * factor).clamp(1.0, _maxZoom);
    final centre = size.center(Offset.zero);
    final moved = centre - (centre - Offset(matrix.storage[12], matrix.storage[13])) * (to / from);
    _transform.value = Matrix4.identity()
      ..translateByDouble(moved.dx.clamp(size.width * (1 - to), 0), moved.dy.clamp(size.height * (1 - to), 0), 0, 1)
      ..scaleByDouble(to, to, to, 1);
  }

  @override
  Widget build(BuildContext context) {
    final colors = MapColors.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final scene = MapScene(widget.geometry, size, flat: _flat);
        return Stack(
          children: [
            Semantics(
              label: '세종대 캠퍼스 지도. 건물별 행사와 공지는 오늘의 캠퍼스 목록에서도 볼 수 있어요.',
              child: InteractiveViewer(
                transformationController: _transform,
                maxScale: _maxZoom,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  // 화면 낭독기로는 건물을 고를 수 없어 목록으로 닿게 둔다
                  excludeFromSemantics: true,
                  // 여기 오는 자리는 확대와 이동을 되돌린 지도 좌표다
                  onTapUp: (details) {
                    final reach = _numberReach / _transform.value.getMaxScaleOnAxis();
                    final at = details.localPosition;
                    final name = scene.numberNear(at, reach) ?? scene.hit(at);
                    if (name != null) widget.onPick(name);
                  },
                  // 끌 때마다 지도 전체를 다시 그리지 않게 한다
                  child: RepaintBoundary(
                    child: CustomPaint(
                      size: size,
                      painter: MapPainter(
                        geometry: widget.geometry,
                        scene: scene,
                        colors: colors,
                        live: widget.live,
                        selected: widget.selected,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            IgnorePointer(
              child: ClipRect(
                child: CustomPaint(
                  size: size,
                  painter: LabelPainter(
                    transform: _transform,
                    scene: scene,
                    colors: colors,
                    textScaler: MediaQuery.textScalerOf(context),
                    live: widget.live,
                    selected: widget.selected,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 8,
                children: [
                  _ControlGroup(
                    direction: Axis.horizontal,
                    children: [
                      _Control(label: '2D', pressed: _flat, onTap: () => setState(() => _flat = true)),
                      _Control(label: '3D', pressed: !_flat, onTap: () => setState(() => _flat = false)),
                    ],
                  ),
                  _ControlGroup(
                    direction: Axis.vertical,
                    children: [
                      _Control(label: '+', tooltip: '확대', onTap: () => _zoom(1.5, size)),
                      _Control(label: '−', tooltip: '축소', onTap: () => _zoom(1 / 1.5, size)),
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
  const _ControlGroup({required this.direction, required this.children});

  final Axis direction;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = MapColors.of(context).base;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colors.bgFloating,
        border: Border.all(color: colors.strokeWeak),
        borderRadius: BorderRadius.circular(AppRadius.r4),
      ),
      child: Flex(direction: direction, mainAxisSize: MainAxisSize.min, children: children),
    );
  }
}

class _Control extends StatelessWidget {
  const _Control({required this.label, required this.onTap, this.pressed, this.tooltip});

  final String label;
  final String? tooltip;

  /// 켜고 끄는 버튼이면 지금 켜졌는지.
  final bool? pressed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = MapColors.of(context).base;
    final on = pressed ?? false;
    final button = Semantics(
      button: true,
      selected: pressed,
      child: Material(
        color: on ? colors.fgNeutral : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.r3),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 40,
            child: Center(
              child: Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(color: on ? colors.bgDefault : colors.fgMuted),
              ),
            ),
          ),
        ),
      ),
    );
    final text = tooltip;
    return text == null ? button : Tooltip(message: text, child: button);
  }
}
