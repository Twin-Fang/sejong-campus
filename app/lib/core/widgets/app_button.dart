import 'package:flutter/material.dart';

import 'press_scale.dart';
import '../theme/app_font.dart';
import '../theme/app_space.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';

/// 화면의 주요 행동. 폭을 가득 채우는 크림슨 버튼이다. [neutral]은 "이전", "닫기" 같은 곁의 버튼이다.
/// [compact]면 폭을 채우지 않고 글자만큼만 차지한다.
class AppButton extends StatelessWidget {
  const AppButton({super.key, required this.label, required this.onPressed, this.neutral = false, this.compact = false});

  final String label;
  final VoidCallback? onPressed;
  final bool neutral;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return PressScale(
      enabled: onPressed != null,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          minimumSize: compact ? const Size(64, 48) : const Size.fromHeight(56),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
          textStyle: compact ? textTheme.labelLarge : textTheme.titleLarge,
          backgroundColor: neutral ? colors.bgNeutralWeak : colors.fgBrand,
          foregroundColor: neutral ? colors.fgNeutral : AppColors.onSolid,
          disabledBackgroundColor: colors.bgNeutralWeak,
          disabledForegroundColor: colors.fgSubtle,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r4)),
        ),
        child: Text(label),
      ),
    );
  }
}

/// 밑줄만 있는 곁의 행동("건너뛰기", "동의하지 않고 나가기").
class AppLinkButton extends StatelessWidget {
  const AppLinkButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.fgSubtle;
    return TextButton(
      onPressed: onPressed,
      // 왼쪽에 둘 때 본문과 시작하는 곳이 같게 옆 여백을 없앤다
      style: TextButton.styleFrom(foregroundColor: color, padding: EdgeInsets.zero),
      child: Text(
        label,
        style: TextStyle(
          fontSize: AppFont.s15,
          fontWeight: AppFont.semibold,
          decoration: TextDecoration.underline,
          decorationColor: color,
        ),
      ),
    );
  }
}
