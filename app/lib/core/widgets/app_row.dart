import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_haptics.dart';
import '../theme/app_size.dart';
import '../theme/app_space.dart';
import 'app_svg.dart';
import 'line_icon.dart';

const _nextPath = 'M9 6l6 6-6 6';
const _rowPadding = EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s8);

/// 이름과 값이 있는 한 줄. [onTap]이 있으면 누를 수 있고 오른쪽에 화살표가 붙는다.
class AppRow extends StatelessWidget {
  const AppRow({
    super.key,
    required this.label,
    this.icon,
    this.description,
    this.value,
    this.badge,
    this.onTap,
    this.padding = _rowPadding,
  });

  final String label;

  /// 이름 앞에 놓는 그림 파일.
  final String? icon;
  final String? description;
  final String? value;

  /// 화살표 앞에 놓는 작은 알약 표시.
  final String? badge;
  final VoidCallback? onTap;

  /// 이미 옆 여백이 있는 화면에서는 위아래 여백만 준다.
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return _RowFrame(
      label: label,
      icon: icon,
      description: description,
      padding: padding,
      onTap: onTap,
      children: [
        if (value case final value?) Text(value, style: Theme.of(context).textTheme.bodyMedium),
        if (badge case final badge?)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8, vertical: AppSpace.s2),
            decoration: ShapeDecoration(color: context.colors.bgBrandWeak, shape: const StadiumBorder()),
            child: Text(badge, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: context.colors.fgBrand)),
          ),
        if (onTap != null) LineIcon(_nextPath, size: AppSpace.s20, color: context.colors.fgSubtle),
      ],
    );
  }
}

/// 켜고 끄는 한 줄. 켜면 검정이다. [onChanged]가 null이면 바꿀 수 없다.
class AppSwitchRow extends StatelessWidget {
  const AppSwitchRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.description,
    this.padding = _rowPadding,
  });

  final String label;
  final String? description;
  final bool value;
  final ValueChanged<bool>? onChanged;

  /// 이미 옆 여백이 있는 화면에서는 [EdgeInsets.zero]를 준다.
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    return MergeSemantics(
      child: _RowFrame(
        label: label,
        description: description,
        padding: padding,
        onTap: onChanged == null
            ? null
            : () {
                onChanged(!value);
                AppHaptics.select();
              },
        children: [AppSwitch(value: value, onChanged: onChanged)],
      ),
    );
  }
}

/// 켜고 끄는 스위치. 켜면 검정이다. [onChanged]가 null이면 바꿀 수 없다.
class AppSwitch extends StatelessWidget {
  const AppSwitch({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final onChanged = this.onChanged;
    return Switch(
      value: value,
      onChanged: onChanged == null
          ? null
          : (value) {
              onChanged(value);
              AppHaptics.select();
            },
      activeThumbColor: colors.bgDefault,
      activeTrackColor: colors.fgNeutral,
      inactiveThumbColor: colors.bgFloating,
      inactiveTrackColor: colors.fgPlaceholder,
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    );
  }
}

class _RowFrame extends StatelessWidget {
  const _RowFrame({
    required this.label,
    required this.onTap,
    required this.children,
    this.icon,
    this.description,
    this.padding = _rowPadding,
  });

  final String label;
  final String? icon;
  final String? description;
  final VoidCallback? onTap;
  final List<Widget> children;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: padding,
          child: Row(
            spacing: AppSpace.s8,
            children: [
              if (icon case final icon?)
                Padding(
                  padding: const EdgeInsets.only(right: AppSpace.s4),
                  // 색 아이콘은 선 아이콘보다 크게 그려야 모양이 보인다
                  child: AppSvg(
                    icon,
                    height: icon.startsWith('assets/icons/menu/') ? AppSize.menuIcon : AppSize.rowIcon,
                  ),
                ),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: textTheme.bodyLarge),
                    if (description case final description?) Text(description, style: textTheme.bodyMedium),
                  ],
                ),
              ),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}
