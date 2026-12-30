import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../auth/domain/entities/avatar.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../providers/study_timer_provider.dart';
import '../study_timer_labels.dart';

const _size = 232.0;
const _stroke = 8.0;
const _faceSize = 52.0;
const _timeSize = 44.0;
const _lap = Duration.secondsPerHour;

/// 한 시간에 한 바퀴 도는 고리와 그 안의 시간. 초마다 이 안만 다시 그린다.
class StudyRing extends ConsumerWidget {
  const StudyRing({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (:isRunning, :shown, :today, :isEnded) = ref.watch(
      studyTimerProvider.select(
        (view) => (
          isRunning: view.running != null,
          shown: view.running != null ? view.elapsedSeconds : view.ended?.seconds ?? view.todaySeconds,
          today: studyTime(view.todaySeconds),
          isEnded: view.ended != null,
        ),
      ),
    );
    final colors = context.colors, textTheme = Theme.of(context).textTheme;
    final isTotal = !isRunning && !isEnded;
    return Semantics(
      container: true,
      label: isTotal
          ? '오늘 공부한 시간 $today'
          : '${isRunning ? '공부한 지' : '이번에 공부한 시간'} ${studyTime(shown)}, 오늘 공부한 시간 $today',
      excludeSemantics: true,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _RingPainter(
            portion: isRunning ? shown % _lap / _lap : null,
            track: colors.bgNeutralWeak,
            color: colors.fgBrand,
          ),
          child: SizedBox.square(
            dimension: _size,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AvatarImage(currentOf(ref.watch(meProvider))?.avatar ?? gateFace, size: _faceSize, hasBorder: false),
                  const SizedBox(height: AppSpace.s4),
                  // 고리의 크기가 정해져 있어 시간은 글자 크기 설정을 따르지 않는다
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      studyClock(shown),
                      textScaler: TextScaler.noScaling,
                      style: TextStyle(
                        fontSize: _timeSize,
                        height: 1.2,
                        fontWeight: AppFont.bold,
                        letterSpacing: _timeSize * -.02,
                        color: colors.fgNeutral,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  Text(
                    isTotal ? '오늘 공부한 시간' : '오늘 $today',
                    textAlign: TextAlign.center,
                    textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
                    style: textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// [portion]만큼 12시부터 시계 방향으로 찬다. 멈춰 있으면 null이다.
class _RingPainter extends CustomPainter {
  const _RingPainter({required this.portion, required this.track, required this.color});

  final double? portion;
  final Color track;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..strokeCap = StrokeCap.round;
    final circle = (Offset.zero & size).deflate(_stroke / 2);
    canvas.drawOval(circle, paint..color = track);
    if (portion case final portion?) {
      canvas.drawArc(circle, -math.pi / 2, math.pi * 2 * portion, false, paint..color = color);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.portion != portion || old.track != track || old.color != color;
}
