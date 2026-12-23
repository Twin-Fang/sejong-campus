import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../domain/entities/notice_category.dart';
import 'category_icon.dart';

const _height = 240.0;
const _hubWidth = 104.0;
const _hubHeight = 56.0;
const _reach = 128.0; // 가운데에서 분야까지의 가장 먼 거리
const _most = 6; // 이보다 많으면 이름이 겹친다

/// 나에게서 선이 뻗어 관심 분야가 하나씩 이어지는 그림. [onPick]이 있으면 분야를 누를 수 있다.
class InterestRays extends StatefulWidget {
  const InterestRays({super.key, required this.categories, this.onPick});

  final List<NoticeCategory> categories;
  final ValueChanged<NoticeCategory>? onPick;

  @override
  State<InterestRays> createState() => _InterestRaysState();
}

class _InterestRaysState extends State<InterestRays> with SingleTickerProviderStateMixin {
  late final _time = AnimationController(vsync: this, duration: AppMotion.connect);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_time.isCompleted || _time.isAnimating) return;
    MediaQuery.disableAnimationsOf(context) ? _time.value = 1 : _time.forward();
  }

  @override
  void dispose() {
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final hubs = widget.categories.take(_most).toList();
    // 선이 닿을 때쯤 분야가 떠오른다
    final step = .5 / hubs.length;
    final lines = [
      for (var i = 0; i < hubs.length; i++)
        _time.drive(CurveTween(curve: Interval(i * step, i * step + .3, curve: AppMotion.standard))),
    ];
    final pops = [
      for (var i = 0; i < hubs.length; i++)
        _time.drive(CurveTween(curve: Interval(i * step + .2, i * step + .5, curve: AppMotion.enter))),
    ];
    return SizedBox(
      height: _height,
      child: LayoutBuilder(
        builder: (context, box) {
          final centre = Offset(box.maxWidth / 2, _height / 2);
          final spots = [
            for (var i = 0; i < hubs.length; i++)
              centre +
                  Offset.fromDirection(
                    -math.pi / 2 + i * 2 * math.pi / hubs.length,
                    1,
                  ).scale(math.min((box.maxWidth - _hubWidth) / 2, _reach), (_height - _hubHeight) / 2),
          ];
          return Stack(
            children: [
              Positioned.fill(child: CustomPaint(painter: _RayPainter(_time, lines, centre, spots, colors.strokeWeak))),
              for (final (index, hub) in hubs.indexed)
                Positioned(
                  left: spots[index].dx - _hubWidth / 2,
                  top: spots[index].dy - _hubHeight / 2,
                  width: _hubWidth,
                  height: _hubHeight,
                  child: FadeTransition(
                    opacity: pops[index],
                    child: ScaleTransition(scale: pops[index], child: _hub(hub, colors, textTheme)),
                  ),
                ),
              Positioned(
                left: centre.dx - AppSpace.s28,
                top: centre.dy - AppSpace.s28,
                child: CircleAvatar(
                  radius: AppSpace.s28,
                  backgroundColor: colors.fgNeutral,
                  child: Text('나', style: textTheme.titleLarge?.copyWith(color: colors.bgDefault)),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _hub(NoticeCategory category, AppColors colors, TextTheme textTheme) {
    final onPick = widget.onPick;
    return Semantics(
      button: onPick != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPick == null
            ? null
            : () {
                AppHaptics.select();
                onPick(category);
              },
        child: ColoredBox(
          color: colors.bgDefault,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              LineIcon(category.iconPath, color: colors.fgBrand),
              Text(
                category.label,
                maxLines: 1,
                textScaler: TextScaler.noScaling,
                style: textTheme.labelSmall?.copyWith(color: colors.fgNeutral, fontWeight: AppFont.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RayPainter extends CustomPainter {
  _RayPainter(Listenable time, this.lines, this.centre, this.spots, this.color) : super(repaint: time);

  final List<Animation<double>> lines;
  final Offset centre;
  final List<Offset> spots;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = color
      ..strokeWidth = 2;
    for (final (index, spot) in spots.indexed) {
      canvas.drawLine(centre, Offset.lerp(centre, spot, lines[index].value)!, line);
    }
  }

  @override
  bool shouldRepaint(_RayPainter old) => true;
}
