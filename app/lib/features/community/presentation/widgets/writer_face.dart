import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/line_icon.dart';

const _facePath = 'M12 6.5a4 4 0 1 0 0 8a4 4 0 1 0 0-8ZM4 25a8 8 0 0 1 16 0Z';

/// 글과 댓글을 쓴 사람의 자리에 놓는 기본 얼굴. 서버가 누구인지 주지 않아 모두 같다.
class WriterFace extends StatelessWidget {
  const WriterFace({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(6),
    child: ColoredBox(
      color: context.colors.fgPlaceholder,
      child: LineIcon(_facePath, size: size, color: AppColors.onSolid, filled: true, strokeWidth: 0),
    ),
  );
}
