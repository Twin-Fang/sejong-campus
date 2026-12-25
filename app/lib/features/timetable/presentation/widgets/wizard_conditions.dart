import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/wizard.dart';
import 'lecture_button.dart';

const _days = ['월', '화', '수', '목', '금'];
const _credits = [(9, 12), (12, 15), (12, 18), (15, 18), (18, 21)];

/// 고른 조건을 칩으로 보여 준다. 채운 칩을 누르면 빼고, 빈 칩을 누르면 더한다.
class WizardConditions extends StatelessWidget {
  const WizardConditions({super.key, required this.condition, required this.notes, required this.onChanged});

  final WizardCondition condition;

  /// 글에서 지키지 못한 말.
  final List<String> notes;

  /// 만드는 동안에는 null이다.
  final ValueChanged<WizardCondition>? onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    VoidCallback? to(WizardCondition next) => onChanged == null ? null : () => onChanged!(next);
    final credits = (condition.minCredits, condition.maxCredits);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s12,
      children: [
        Semantics(header: true, child: Text('조건', style: textTheme.titleLarge)),
        Text(keepWords('누르면 추가되고, 다시 누르면 빠져요.'), style: textTheme.bodyMedium),
        Wrap(
          spacing: AppSpace.s8,
          runSpacing: AppSpace.s8,
          children: [
            for (final chip in condition.chips) AppChip(label: chip.label, selected: true, onTap: to(chip.without)),
            for (final day in _days)
              if (!condition.freeDays.contains(day))
                AppChip(
                  label: '$day요일 비우기',
                  selected: false,
                  onTap: to(condition.copyWith(freeDays: [...condition.freeDays, day])),
                ),
            if (condition.startAfter == null)
              AppChip(
                label: '10시 이후 시작',
                selected: false,
                onTap: to(condition.copyWith(startAfter: () => '10:00')),
              ),
            if (!condition.blocks.contains(WizardCondition.lunch))
              AppChip(
                label: '점심시간 비우기',
                selected: false,
                onTap: to(condition.copyWith(blocks: [...condition.blocks, WizardCondition.lunch])),
              ),
            if (!condition.avoidBackToBack)
              AppChip(label: '연강 줄이기', selected: false, onTap: to(condition.copyWith(avoidBackToBack: true))),
            if (!condition.excludeOnline)
              AppChip(label: '온라인 강의 빼기', selected: false, onTap: to(condition.copyWith(excludeOnline: true))),
          ],
        ),
        Text('학점', style: textTheme.bodyLarge),
        Wrap(
          spacing: AppSpace.s8,
          runSpacing: AppSpace.s8,
          children: [
            for (final (low, high) in {..._credits, credits})
              AppChip(
                label: '$low~$high학점',
                selected: (low, high) == credits,
                onTap: to(condition.copyWith(minCredits: low, maxCredits: high)),
              ),
          ],
        ),
        for (final note in notes)
          Semantics(liveRegion: true, child: Text(keepWords(note), style: textTheme.bodyMedium)),
      ],
    );
  }
}

/// 원하는 것을 글로 적는 칸. 누르면 AI가 조건으로 바꾼다.
class WishField extends StatelessWidget {
  const WishField({
    super.key,
    required this.label,
    required this.hint,
    required this.price,
    required this.controller,
    required this.reading,
    required this.onSubmit,
  });

  final String label;
  final String hint;
  final int price;
  final TextEditingController controller;
  final bool reading;
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.s8,
    children: [
      AppTextField(label: label, hint: hint, controller: controller, minLines: 2, maxLines: 4, maxLength: 300),
      // 글자를 크게 키우면 버튼이 아래 줄로 내려간다
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpace.s8,
        children: [
          Text('$price 크레딧', style: Theme.of(context).textTheme.labelLarge?.copyWith(color: context.colors.fgBrand)),
          LectureButton(
            label: reading ? '읽고 있어요' : '조건으로 바꾸기',
            semanticsLabel: reading ? '읽고 있어요' : '조건으로 바꾸기',
            onPressed: onSubmit,
          ),
        ],
      ),
    ],
  );
}
