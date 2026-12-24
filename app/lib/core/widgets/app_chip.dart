import 'package:flutter/material.dart';

import '../theme/app_haptics.dart';
import '../theme/app_radius.dart';
import '../theme/app_space.dart';
import '../theme/app_colors.dart';

/// 여럿 가운데 고르는 칩. 테두리만 두고, 고르면 옅은 크림슨 바탕에 크림슨 테두리다.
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
        color: selected ? colors.bgBrandWeak : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.r3),
          side: BorderSide(color: selected ? colors.fgBrand : colors.strokeWeak, width: selected ? 1.5 : 1),
        ),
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
                  ?.copyWith(color: selected ? colors.fgBrand : colors.fgMuted),
            ),
          ),
        ),
      ),
    );
  }
}
