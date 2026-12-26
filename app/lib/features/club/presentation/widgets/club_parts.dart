import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../campus_guide/presentation/widgets/folded.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/club_activity.dart';

const _nextPath = 'M9 6l6 6-6 6';
const _checkPath = 'M5 12.500l4.500 4.500L19 7.500';
const _checkSize = 24.0;

/// 덩어리의 제목. [count]는 제목 옆의 작은 글이다.
class ClubHeading extends StatelessWidget {
  const ClubHeading(this.text, {super.key, this.count, this.isHot = false});

  final String text;
  final String? count;

  /// 눈에 띄어야 하는 좋은 소식이면 대표색이다.
  final bool isHot;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s28, bottom: AppSpace.s4),
      child: Semantics(
        header: true,
        child: Text.rich(
          TextSpan(
            text: keepWords(text),
            children: [if (count case final count?) TextSpan(text: '  $count', style: textTheme.bodyMedium)],
          ),
          style: isHot ? textTheme.titleLarge?.copyWith(color: context.colors.fgBrand) : textTheme.titleLarge,
        ),
      ),
    );
  }
}

/// 곁의 설명 글.
class ClubNote extends StatelessWidget {
  const ClubNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
    child: Text(keepWords(text), style: Theme.of(context).textTheme.bodyMedium),
  );
}

/// 눌러서 여는 한 줄. [state]는 제목 아래의 굵은 글이고, [isTodo]면 대표색이다.
class ClubTapRow extends StatelessWidget {
  const ClubTapRow({
    super.key,
    required this.title,
    required this.onTap,
    this.about = '',
    this.state = '',
    this.isTodo = false,
    this.lead,
    this.mark,
    this.tail,
    this.trailing,
  });

  final String title;
  final VoidCallback? onTap;
  final String about;
  final String state;
  final bool isTodo;
  final Widget? lead;

  /// 제목 바로 뒤에 붙는 표시.
  final Widget? mark;

  /// 화살표 앞에 놓는 짧은 글.
  final Widget? tail;

  /// 화살표 대신 놓는 버튼.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    return Row(
      children: [
        Expanded(
          child: MergeSemantics(
            child: Semantics(
              button: onTap != null,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
                  child: Row(
                    spacing: AppSpace.s12,
                    children: [
                      ?lead,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              spacing: AppSpace.s4,
                              children: [
                                Flexible(
                                  child: Text(
                                    keepWords(title),
                                    style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold),
                                  ),
                                ),
                                ?mark,
                              ],
                            ),
                            if (about.isNotEmpty) Text(keepWords(about), style: textTheme.bodyMedium),
                            if (state.isNotEmpty)
                              Text(
                                keepWords(state),
                                style: textTheme.bodyMedium?.copyWith(
                                  fontWeight: AppFont.bold,
                                  color: isTodo ? colors.fgBrand : colors.fgNeutral,
                                ),
                              ),
                          ],
                        ),
                      ),
                      ?tail,
                      if (trailing == null && onTap != null) LineIcon(_nextPath, size: 20, color: colors.fgSubtle),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// 이름과 값 한 줄. 값이 없으면 그리지 않는다.
class ClubFact extends StatelessWidget {
  const ClubFact(this.label, this.value, {super.key});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final value = this.value;
    if (value == null) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s12,
          children: [
            Expanded(flex: 2, child: Text(label, style: textTheme.bodyMedium)),
            Expanded(flex: 5, child: Text(keepWords(value), style: textTheme.bodyLarge)),
          ],
        ),
      ),
    );
  }
}

/// 곁의 버튼을 글자만큼의 폭으로 나란히 둔다. 자리가 모자라면 다음 줄로 넘어간다.
class ClubButtons extends StatelessWidget {
  const ClubButtons(this.buttons, {super.key});

  /// 누를 수 없으면 null이다.
  final List<(String, VoidCallback?)> buttons;

  @override
  Widget build(BuildContext context) => buttons.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
          child: Wrap(
            spacing: AppSpace.s8,
            runSpacing: AppSpace.s8,
            children: [
              for (final (label, onPressed) in buttons)
                AppButton(label: label, neutral: true, compact: true, onPressed: onPressed),
            ],
          ),
        );
}

/// 둘 가운데 하나를 고르는 버튼. 고른 것이 대표색이다.
class ClubPair extends StatelessWidget {
  const ClubPair(this.buttons, {super.key});

  final List<({String label, bool selected, VoidCallback? onPressed})> buttons;

  @override
  Widget build(BuildContext context) {
    // 큰 글자에서는 버튼 이름이 끊기지 않게 위아래로 놓는다
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final children = [
      for (final it in buttons)
        Semantics(
          selected: it.selected,
          child: AppButton(label: it.label, neutral: !it.selected, onPressed: it.onPressed),
        ),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
      child: large
          ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpace.s8, children: children)
          : Row(
              spacing: AppSpace.s8,
              children: [for (final child in children) Expanded(child: child)],
            ),
    );
  }
}

/// 고르는 한 줄. [many]면 여러 개를 고를 수 있어 네모이고, 아니면 동그라미다.
class ClubChoice extends StatelessWidget {
  const ClubChoice({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.about = '',
    this.many = false,
  });

  final String label;
  final String about;
  final bool selected;
  final bool many;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Semantics(
        checked: selected,
        inMutuallyExclusiveGroup: !many,
        child: InkWell(
          onTap: onTap == null
              ? null
              : () {
                  AppHaptics.select();
                  onTap!();
                },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
              child: Row(
                spacing: AppSpace.s12,
                children: [
                  Container(
                    width: _checkSize,
                    height: _checkSize,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(many ? AppSpace.s6 : _checkSize / 2),
                      color: selected ? colors.fgBrand : null,
                      border: selected ? null : Border.all(color: colors.fgPlaceholder, width: 2),
                    ),
                    child: selected ? const LineIcon(_checkPath, size: 16, color: AppColors.onSolid) : null,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(keepWords(label), style: textTheme.bodyLarge),
                        if (about.isNotEmpty) Text(keepWords(about), style: textTheme.bodyMedium),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 접어 둔 이름 목록. 아무도 없으면 그리지 않는다. about은 이름 아래에 적는다(다른 동아리).
class ClubNames extends StatelessWidget {
  const ClubNames({super.key, required this.title, required this.people});

  final String title;
  final List<({ClubName person, String about})> people;

  @override
  Widget build(BuildContext context) {
    if (people.isEmpty) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;
    return Folded(
      title: '$title ${people.length}명',
      children: [
        for (final (:person, :about) in people)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s6),
            child: Row(
              spacing: AppSpace.s12,
              children: [
                AvatarImage(person.avatar, size: 32),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(keepWords(person.name), style: textTheme.bodyLarge),
                      if (about.isNotEmpty) Text(keepWords(about), style: textTheme.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// 하루에 한 번 하는 일을 오늘 했는지.
bool isDoneToday(DateTime? day) => day != null && daysLeft(day) == 0;

/// 읽지 않았거나 답하지 않은 사람에게 다시 알리는 버튼의 글. 오늘 알렸으면 누를 수 없다.
(String, VoidCallback?) remindButton(int waiting, DateTime? remindedOn, VoidCallback? onRemind) =>
    isDoneToday(remindedOn) ? ('오늘 다시 알렸어요', null) : ('$waiting명에게 다시 알리기', onRemind);
