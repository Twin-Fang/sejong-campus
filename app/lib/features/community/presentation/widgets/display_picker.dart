import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_chip.dart';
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
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(keepWords('이름을 어떻게 보여 줄까요?'), style: textTheme.titleLarge),
        const SizedBox(height: AppSpace.s12),
        Wrap(
          spacing: AppSpace.s8,
          runSpacing: AppSpace.s8,
          children: [
            for (final display in AuthorDisplay.values)
              AppChip(label: display.label, selected: display == selected, onTap: () => onSelect(display)),
          ],
        ),
        const SizedBox(height: AppSpace.s14),
        Text(selected.nameOf(me), style: textTheme.bodyLarge),
        const SizedBox(height: AppSpace.s4),
        Text(keepWords('올린 뒤에는 이름 표시를 바꿀 수 없어요. 관리자는 익명으로 쓴 글도 누가 썼는지 볼 수 있어요.'), style: textTheme.bodyMedium),
      ],
    );
  }
}
