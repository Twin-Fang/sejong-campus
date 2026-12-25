import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';

const _downPath = 'M6 9l6 6 6-6';

/// 누르면 고르는 창이 올라오는 버튼. 지금 고른 것을 보여 준다.
class PickButton extends StatelessWidget {
  const PickButton({
    super.key,
    required this.label,
    required this.color,
    required this.onPressed,
    this.semanticsLabel,
    this.filled = false,
  });

  final String label;
  final String? semanticsLabel;
  final Color color;
  final bool filled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      foregroundColor: color,
      backgroundColor: filled ? context.colors.bgNeutralWeak : null,
      minimumSize: const Size(0, 44),
      padding: filled ? const EdgeInsets.symmetric(horizontal: AppSpace.s12) : EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r3)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpace.s4,
      children: [
        Flexible(
          child: Text(
            label,
            semanticsLabel: semanticsLabel,
            style: const TextStyle(fontSize: AppFont.s15, fontWeight: AppFont.bold),
          ),
        ),
        LineIcon(_downPath, size: 16, color: color),
      ],
    ),
  );
}

/// 머리줄 오른쪽의 올리기.
class SubmitButton extends StatelessWidget {
  const SubmitButton({super.key, required this.busy, required this.onPressed});

  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      minimumSize: const Size(0, 40),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
      backgroundColor: context.colors.fgBrand,
      foregroundColor: AppColors.onSolid,
      disabledBackgroundColor: context.colors.bgNeutralWeak,
      disabledForegroundColor: context.colors.fgSubtle,
      shape: const StadiumBorder(),
      textStyle: Theme.of(context).textTheme.labelLarge,
    ),
    child: Text(busy ? '올리고 있어요' : '올리기'),
  );
}
