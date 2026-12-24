import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_space.dart';

const _dot = 7.0;

/// 누르지 못하는 상태 표시. 버튼과 헷갈리지 않게 바탕 없이 점과 글자만 둔다. [active]면 지금 유효한 상태다.
class StateLabel extends StatelessWidget {
  const StateLabel(this.label, {super.key, this.active = false});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final color = active ? context.colors.fgBrand : context.colors.fgMuted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpace.s6,
      children: [
        Container(
          width: _dot,
          height: _dot,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        Flexible(
          child: Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color)),
        ),
      ],
    );
  }
}
