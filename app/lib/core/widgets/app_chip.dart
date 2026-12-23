import 'package:flutter/material.dart';

import '../theme/app_haptics.dart';
import '../theme/app_space.dart';
import '../theme/app_colors.dart';

/// 알약 모양 칩. 고르면 크림슨으로 채운다.
class AppChip extends StatelessWidget {
  const AppChip({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;

  /// 보여 주기만 하고 누를 것이 없으면 null이다.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: onTap != null,
      selected: selected,
      child: Material(
        color: selected ? colors.fgBrand : colors.bgNeutralWeak,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap == null
              ? null
              : () {
                  AppHaptics.select();
                  onTap!();
                },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s10),
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: selected ? AppColors.onSolid : colors.fgNeutral),
            ),
          ),
        ),
      ),
    );
  }
}
