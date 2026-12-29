import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../game/presentation/game_labels.dart' show removePath;
import '../../domain/entities/quiz.dart';
import '../quiz_labels.dart';
import 'quiz_parts.dart';

/// O/X와 객관식의 답 고르기. [onPick]이 없으면 이미 냈거나, 진행만 하거나 구경하는 화면이다. [isSent]면 고른 것만 진하게 남긴다.
class QuizAnswers extends StatelessWidget {
  const QuizAnswers({super.key, required this.question, this.picked = '', this.isSent = false, this.onPick});

  final QuizRoomQuestion question;
  final String picked;
  final bool isSent;
  final ValueChanged<String>? onPick;

  @override
  Widget build(BuildContext context) => question.kind == QuizKind.ox
      ? _OxGrid(height: question.imagePath == null ? 300 : 170, builder: (value) => _option(context, value))
      : DecoratedBox(
          decoration: _line(context, top: true, bottom: false),
          child: Column(
            children: [for (var number = 1; number <= question.choices.length; number++) _option(context, '$number')],
          ),
        );

  Widget _option(BuildContext context, String value) {
    final isPicked = picked == value, isOff = isSent && !isPicked, isOx = question.kind == QuizKind.ox;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: onPick == null && !isSent ? null : isPicked,
      label: isOx ? value : null,
      child: InkWell(
        onTap: onPick == null
            ? null
            : () {
                AppHaptics.select();
                onPick!(value);
              },
        child: isOx ? _ox(context, value, isPicked, isOff) : _choice(context, value, isPicked, isOff),
      ),
    );
  }

  Widget _ox(BuildContext context, String value, bool isPicked, bool isOff) {
    final colors = context.colors;
    return Ink(
      color: isPicked ? colors.bgBrandWeak : null,
      child: Center(
        child: OxMark(
          value,
          size: 104,
          color: isPicked ? colors.fgBrand : (isOff ? colors.fgPlaceholder : colors.fgNeutral),
        ),
      ),
    );
  }

  Widget _choice(BuildContext context, String value, bool isPicked, bool isOff) {
    final colors = context.colors;
    return Container(
      constraints: const BoxConstraints(minHeight: 72),
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
      decoration: _line(context),
      child: Row(
        spacing: AppSpace.s16,
        children: [
          _Badge(
            size: 40,
            fill: isPicked ? colors.fgBrand : null,
            child: Text(
              value,
              style: TextStyle(
                fontSize: AppFont.s18,
                fontWeight: AppFont.extraBold,
                color: isPicked ? AppColors.onSolid : (isOff ? colors.fgSubtle : colors.fgNeutral),
              ),
            ),
          ),
          Expanded(
            child: Text(
              keepWords(question.choices[int.parse(value) - 1]),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: isPicked ? AppFont.extraBold : AppFont.semibold,
                color: isOff ? colors.fgSubtle : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

BoxDecoration _line(BuildContext context, {bool top = false, bool bottom = true}) {
  final side = BorderSide(color: context.colors.strokeWeak);
  return BoxDecoration(
    border: Border(top: top ? side : BorderSide.none, bottom: bottom ? side : BorderSide.none),
  );
}

/// O와 X를 나란히 놓는 칸. [height]는 가장 낮은 높이다.
class _OxGrid extends StatelessWidget {
  const _OxGrid({required this.height, required this.builder});

  final double height;
  final Widget Function(String value) builder;

  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(minHeight: height),
    decoration: _line(context, top: true),
    // 글자를 크게 쓰면 비율과 "내 답"이 칸보다 길어진다
    child: IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: builder('O')),
          VerticalDivider(width: 1, color: context.colors.strokeWeak),
          Expanded(child: builder('X')),
        ],
      ),
    ),
  );
}

class _Badge extends StatelessWidget {
  const _Badge({required this.size, required this.child, this.fill});

  final double size;
  final Color? fill;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: fill,
      border: fill == null ? Border.all(color: context.colors.fgPlaceholder, width: 1.5) : null,
    ),
    child: MediaQuery.withNoTextScaling(child: child),
  );
}

/// 이미 낸 단답형의 답.
class QuizSentAnswer extends StatelessWidget {
  const QuizSentAnswer(this.answer, {super.key});

  final String answer;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      constraints: const BoxConstraints(minHeight: 72),
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
      decoration: _line(context, top: true),
      child: Row(
        spacing: AppSpace.s16,
        children: [
          _Badge(
            size: 40,
            fill: context.colors.fgBrand,
            child: const LineIcon(checkPath, size: 22, color: AppColors.onSolid),
          ),
          Expanded(
            child: Text(answer, style: textTheme.titleLarge?.copyWith(fontWeight: AppFont.extraBold)),
          ),
          Text('낸 답', style: textTheme.bodyMedium),
        ],
      ),
    );
  }
}

/// 끝난 문제의 정답과, 답마다 고른 비율과 인원. 비율은 내지 않은 사람까지 함께 푸는 전체가 기준이다.
class QuizOutcome extends StatelessWidget {
  const QuizOutcome({super.key, required this.question, required this.counts});

  final QuizReveal question;
  final QuizCounts counts;

  double _shareOf(int count) => counts.players == 0 ? 0 : count / counts.players;

  @override
  Widget build(BuildContext context) {
    final QuizReveal(:kind, :choices, :answers, :myAnswer, :isMyAnswerRight) = question;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (kind == QuizKind.ox)
          _OxGrid(height: 172, builder: (value) => _ox(context, value))
        else
          DecoratedBox(
            decoration: _line(context, top: true, bottom: false),
            child: Column(
              children: kind == QuizKind.choice
                  ? [
                      for (final (index, choice) in choices.indexed)
                        _row(
                          context,
                          mark: '${index + 1}',
                          text: choice,
                          count: counts.choices['${index + 1}'] ?? 0,
                          isRight: answers.contains('${index + 1}'),
                          isMine: myAnswer == '${index + 1}',
                        ),
                    ]
                  : [
                      _row(
                        context,
                        text: answers.join(', '),
                        count: counts.correct,
                        isRight: true,
                        isMine: isMyAnswerRight == true,
                      ),
                      _row(
                        context,
                        text: isMyAnswerRight == false ? '틀린 답: $myAnswer' : '틀린 답',
                        count: counts.wrong,
                        isRight: false,
                        isMine: isMyAnswerRight == false,
                      ),
                    ],
            ),
          ),
        if (counts.unanswered > 0)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s10),
            child: Row(
              children: [
                Expanded(child: Text(keepWords('제출하지 않은 사람'), style: Theme.of(context).textTheme.bodyMedium)),
                _share(context, counts.unanswered),
              ],
            ),
          ),
      ],
    );
  }

  Widget _share(BuildContext context, int count, {Color? color, double size = AppFont.s14}) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: '${(_shareOf(count) * 100).round()}%',
          style: TextStyle(fontWeight: AppFont.extraBold, color: color ?? context.colors.fgNeutral),
        ),
        TextSpan(text: ' · $count명'),
      ],
    ),
    style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: size, fontWeight: AppFont.bold, color: color),
  );

  Widget _ox(BuildContext context, String value) {
    final colors = context.colors, isRight = question.answers.contains(value);
    return MergeSemantics(
      child: Semantics(
        label: isRight ? '$value 정답' : value,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: AppSpace.s4,
          children: [
            OxMark(value, size: 84, color: isRight ? colors.fgPositive : colors.fgPlaceholder),
            _share(
              context,
              counts.choices[value] ?? 0,
              color: isRight ? colors.fgPositive : colors.fgMuted,
              size: AppFont.s15,
            ),
            if (question.myAnswer == value) const _MineTag(),
          ],
        ),
      ),
    );
  }

  /// 답 한 줄. [mark]가 없으면 단답형이라 맞고 틀린 그림만 보인다.
  Widget _row(
    BuildContext context, {
    required String text,
    required int count,
    required bool isRight,
    required bool isMine,
    String? mark,
  }) {
    final colors = context.colors, isWrong = isMine && !isRight;
    final fill = isRight ? colors.fgPositive : (isWrong || mark == null ? colors.fgSubtle : null);
    return MergeSemantics(
      child: Semantics(
        label: isRight ? '정답' : null,
        child: Container(
          constraints: const BoxConstraints(minHeight: 58),
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
          decoration: _line(context),
          child: Row(
            spacing: AppSpace.s12,
            children: [
              _Badge(
                size: 34,
                fill: fill,
                child: isRight || mark == null
                    ? LineIcon(isRight ? checkPath : removePath, size: 20, color: AppColors.onSolid)
                    : Text(
                        mark,
                        style: TextStyle(
                          fontSize: AppFont.s16,
                          fontWeight: AppFont.extraBold,
                          color: fill == null ? colors.fgSubtle : AppColors.onSolid,
                        ),
                      ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpace.s6,
                  children: [
                    Text.rich(
                      TextSpan(
                        text: keepWords(text),
                        children: [
                          if (isMine)
                            const WidgetSpan(
                              alignment: PlaceholderAlignment.middle,
                              child: Padding(
                                padding: EdgeInsets.only(left: AppSpace.s8),
                                child: _MineTag(),
                              ),
                            ),
                        ],
                      ),
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: isRight ? AppFont.extraBold : AppFont.semibold,
                        color: isRight ? null : colors.fgSubtle,
                      ),
                    ),
                    QuizBar(value: _shareOf(count), color: isRight ? colors.fgPositive : colors.fgPlaceholder),
                  ],
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 86),
                child: Align(
                  alignment: Alignment.centerRight,
                  heightFactor: 1,
                  widthFactor: 1,
                  child: _share(context, count, color: isRight ? colors.fgPositive : null),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MineTag extends StatelessWidget {
  const _MineTag();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8, vertical: AppSpace.s2),
    decoration: ShapeDecoration(color: context.colors.fgNeutral, shape: const StadiumBorder()),
    child: Text(
      '내 답',
      style: TextStyle(fontSize: AppFont.s12, fontWeight: AppFont.bold, color: context.colors.bgDefault),
    ),
  );
}
