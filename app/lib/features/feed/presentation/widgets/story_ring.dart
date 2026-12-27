import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../auth/domain/entities/avatar.dart';

const _stroke = 2.5;
const _gap = 3.0;

/// 동그란 캐릭터나 로고와 둘레의 줄. 볼 스토리가 있으면 크림슨, 다 봤으면 회색이다. [progress]면 올리는 만큼 줄이 차오른다.
class StoryRing extends StatelessWidget {
  const StoryRing(this.avatar, {super.key, required this.size, this.logo, this.seen, this.progress});

  final Avatar avatar;

  /// 단체면 캐릭터 대신 줄 안을 채우는 로고.
  final Widget Function(double size)? logo;

  /// 줄까지 더한 지름.
  final double size;

  /// 스토리가 없으면 null이고 줄도 없다.
  final bool? seen;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final seen = this.seen;
    return CustomPaint(
      painter: _RingPainter(
        color: progress != null || seen == false ? colors.fgBrand : colors.strokeWeak,
        track: colors.strokeWeak,
        portion: progress ?? (seen == null ? 0 : 1),
        hasTrack: progress != null,
      ),
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(_stroke + _gap),
        child:
            logo?.call(size - (_stroke + _gap) * 2) ??
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.onSolid,
                border: Border.all(color: colors.strokeWeak),
              ),
              child: Padding(
                // 원에 네모난 그림을 담아 모서리가 잘리지 않게 한다
                padding: EdgeInsets.all(size * .12),
                child: Image.asset(avatar.asset, excludeFromSemantics: true),
              ),
            ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.color, required this.track, required this.portion, required this.hasTrack});

  final Color color;
  final Color track;
  final double portion;
  final bool hasTrack;

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke;
    final rect = (Offset.zero & size).deflate(_stroke / 2);
    if (hasTrack) canvas.drawOval(rect, pen..color = track);
    if (portion > 0) canvas.drawArc(rect, -pi / 2, 2 * pi * portion, false, pen..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.color != color || old.portion != portion || old.hasTrack != hasTrack;
}
