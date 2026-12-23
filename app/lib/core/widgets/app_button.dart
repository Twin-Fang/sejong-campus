import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_radius.dart';

/// 화면의 주요 행동. 폭을 가득 채우는 크림슨 버튼이다.
class AppButton extends StatelessWidget {
  const AppButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        textStyle: Theme.of(context).textTheme.titleLarge,
        backgroundColor: colors.fgBrand,
        foregroundColor: Colors.white,
        disabledBackgroundColor: colors.bgNeutralWeak,
        disabledForegroundColor: colors.fgSubtle,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r4)),
      ),
      child: Text(label),
    );
  }
}
