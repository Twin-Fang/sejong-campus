import 'package:flutter/material.dart';

import 'line_icon.dart';
import 'press_scale.dart';
import '../theme/app_font.dart';
import '../theme/app_space.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';

/// 화면의 주요 행동. 폭을 가득 채우는 크림슨 버튼이다. [neutral]은 "이전", "닫기" 같은 곁의 버튼이다.
/// [compact]면 폭을 채우지 않고 글자만큼만 차지한다.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.neutral = false,
    this.compact = false,
  });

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
        child: Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}

/// 글만 있는 곁의 행동("건너뛰기", "동의하지 않고 나가기").
class AppLinkButton extends StatelessWidget {
  const AppLinkButton({super.key, required this.label, required this.onPressed, this.arrow = false});

  final String label;
  final VoidCallback? onPressed;

  /// 다른 화면으로 가는 글에 `>`를 붙인다.
  final bool arrow;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.fgMuted;
    return TextButton(
      onPressed: onPressed,
      // 왼쪽에 둘 때 본문과 시작하는 곳이 같게 옆 여백을 없앤다
      style: TextButton.styleFrom(foregroundColor: color, padding: EdgeInsets.zero),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpace.s2,
        children: [
          Flexible(
            child: Text(
              label,
              style: const TextStyle(fontSize: AppFont.s15, fontWeight: AppFont.semibold),
            ),
          ),
          if (arrow) LineIcon('M9 6l6 6-6 6', size: AppSpace.s16, color: color),
        ],
      ),
    );
  }
}
