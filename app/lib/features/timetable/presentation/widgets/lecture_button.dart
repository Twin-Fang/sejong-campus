import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// 강의 한 줄 오른쪽의 "넣기", "빼기".
class LectureButton extends StatelessWidget {
  const LectureButton({
    super.key,
    required this.label,
    required this.semanticsLabel,
    required this.onPressed,
    this.isMain = false,
  });

  final String label;

  /// 화면 낭독기가 어느 강의인지 알 수 있게 읽는 말.
  final String semanticsLabel;
  final VoidCallback? onPressed;

  /// 줄에서 가장 먼저 누를 것이면 크림슨으로 채운다.
  final bool isMain;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        backgroundColor: isMain ? colors.fgBrand : colors.bgNeutralWeak,
        foregroundColor: isMain ? AppColors.onSolid : colors.fgNeutral,
        textStyle: Theme.of(context).textTheme.labelLarge,
      ),
      child: Text(label, semanticsLabel: semanticsLabel),
    );
  }
}
