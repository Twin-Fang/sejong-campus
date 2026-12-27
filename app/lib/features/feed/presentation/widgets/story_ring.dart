import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../auth/domain/entities/avatar.dart';
import '../feed_tone.dart';

/// 동그란 얼굴. 네모난 캐릭터의 모서리가 잘리지 않게 원 안에 작게 담는다. [logo]가 있으면 단체라 로고가 원을 채운다.
class RoundFace extends StatelessWidget {
  const RoundFace(this.avatar, {super.key, required this.size, this.logo});

  final Avatar avatar;
  final double size;
  final Widget Function(double size)? logo;

  @override
  Widget build(BuildContext context) =>
      logo?.call(size) ??
      Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * .16),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.onSolid,
          border: Border.all(color: FeedTone.line),
        ),
        child: Image.asset(avatar.asset, excludeFromSemantics: true),
      );
}

/// 동그란 얼굴과 둘레의 줄. 볼 스토리가 있으면 여러 색, 다 봤으면 회색이다. [progress]면 올리는 만큼 줄이 차오른다.
/// 스토리가 없어도 줄의 자리는 비워 둔다.
class StoryRing extends StatelessWidget {
  const StoryRing(
    this.avatar, {
    super.key,
    required this.face,
    this.logo,
    this.seen,
    this.progress,
    this.stroke = 3,
    this.gap = 3.5,
  });

  final Avatar avatar;

  /// 줄을 뺀 얼굴의 지름.
  final double face;
  final Widget Function(double size)? logo;

  /// 스토리가 없으면 null이고 줄도 없다.
  final bool? seen;
  final double? progress;

  /// 줄의 두께와, 얼굴과 줄 사이.
  final double stroke;
  final double gap;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _RingPainter(
      stroke: stroke,
      isBright: progress != null || seen == false,
      portion: progress ?? (seen == null ? 0 : 1),
      hasTrack: progress != null,
    ),
    child: Padding(
      padding: EdgeInsets.all(stroke + gap),
      child: RoundFace(avatar, size: face, logo: logo),
    ),
  );
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.stroke, required this.isBright, required this.portion, required this.hasTrack});

  final double stroke;
  final bool isBright;
  final double portion;
  final bool hasTrack;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = FeedTone.line;
    if (hasTrack || (!isBright && portion > 0)) canvas.drawOval(rect, track);
    if (!isBright || portion == 0) return;
    final bright = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..shader = const SweepGradient(colors: FeedTone.unseen, transform: GradientRotation(-pi / 2)).createShader(rect);
    canvas.drawArc(rect, -pi / 2, 2 * pi * portion, false, bright);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.isBright != isBright || old.portion != portion || old.hasTrack != hasTrack || old.stroke != stroke;
}
