import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../auth/domain/entities/me.dart';
import '../../domain/entities/post.dart';
import '../community_labels.dart';

/// 새 글의 이름 표시를 고르고, 다른 학생에게 어떻게 보이는지 미리 본다.
class DisplayPicker extends StatelessWidget {
  const DisplayPicker({super.key, required this.me, required this.selected, required this.onSelect});

  final Me me;
  final AuthorDisplay selected;
  final ValueChanged<AuthorDisplay> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    // 큰 글자에서는 이름이 끊기지 않게 위아래로 놓는다
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('이름을 어떻게 보여 줄까요?', style: textTheme.titleLarge),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: colors.bgNeutralWeak,
            borderRadius: BorderRadius.circular(AppRadius.r4),
          ),
          child: Flex(
            direction: large ? Axis.vertical : Axis.horizontal,
            crossAxisAlignment: large ? CrossAxisAlignment.stretch : CrossAxisAlignment.center,
            mainAxisSize: large ? MainAxisSize.min : MainAxisSize.max,
            children: [
              for (final display in AuthorDisplay.values)
                large ? _segment(context, display) : Expanded(child: _segment(context, display)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(selected.nameOf(me), style: textTheme.titleLarge?.copyWith(fontSize: 17)),
        const SizedBox(height: 4),
        Text('올린 뒤에는 이름 표시를 바꿀 수 없어요. 관리자는 익명으로 쓴 글도 누가 썼는지 볼 수 있어요.', style: textTheme.bodyMedium),
      ],
    );
  }

  Widget _segment(BuildContext context, AuthorDisplay display) {
    final colors = context.colors;
    final on = display == selected;
    return Semantics(
      button: true,
      selected: on,
      child: Material(
        color: on ? colors.bgDefault : Colors.transparent,
        elevation: on ? 1 : 0,
        borderRadius: BorderRadius.circular(AppRadius.r3),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onSelect(display),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Text(
              display.label,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(color: on ? colors.fgNeutral : colors.fgMuted),
            ),
          ),
        ),
      ),
    );
  }
}
