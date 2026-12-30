import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../domain/entities/study_timer.dart';
import '../study_timer_labels.dart';
import 'study_rank_parts.dart';

const _rankWidth = 34.0;
const _rankSize = 26.0;
const _firstRankSize = 44.0;
const _firstNameSize = 26.0;
const _otherNameSize = 19.0;
const _firstTimeSize = 20.0;
const _topGap = 18.0;
const _barHeight = 4.0;

String studiedCount(int count) => '$count명이 공부했어요';

/// 학과끼리 순위의 1~3위. 큰 글자로 쌓고 1위를 가장 크게 보인다.
class StudyMajorTops extends StatelessWidget {
  const StudyMajorTops(this.entries, {super.key});

  final Iterable<StudyGroupEntry> entries;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s20, AppSpace.s20, AppSpace.s16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: _topGap,
      children: [for (final it in entries) _row(context, it)],
    ),
  );

  Widget _row(BuildContext context, StudyGroupEntry entry) {
    final colors = context.colors, textTheme = Theme.of(context).textTheme;
    final color = entry.isMine ? colors.fgBrand : colors.fgNeutral, isFirst = entry.rank == 1;
    final name = TextStyle(
      fontSize: isFirst ? _firstNameSize : _otherNameSize,
      height: 1.3,
      fontWeight: isFirst ? AppFont.extraBold : AppFont.bold,
      color: color,
    );
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s14,
        children: [
          _Rank(entry.rank!, color: color, size: isFirst ? _firstRankSize : _rankSize),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  keepWords(entry.name),
                  // 이미 큰 글자라 더 키우면 긴 학과 이름이 여러 줄이 된다
                  textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
                  style: name,
                ),
                const SizedBox(height: AppSpace.s2),
                Wrap(
                  spacing: AppSpace.s10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      studyTime(entry.averageSeconds),
                      style: textTheme.bodyLarge?.copyWith(
                        fontSize: isFirst ? _firstTimeSize : null,
                        fontWeight: AppFont.bold,
                        color: color,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(studiedCount(entry.studentCount), style: textTheme.bodyMedium),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 묶음의 큰 순위 숫자.
class _Rank extends StatelessWidget {
  const _Rank(this.rank, {required this.color, this.size = _rankSize});

  final int rank;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: _rankWidth,
    child: Text(
      '$rank',
      semanticsLabel: '$rank위',
      textAlign: TextAlign.center,
      textScaler: TextScaler.noScaling,
      style: TextStyle(
        fontSize: size,
        height: size == _firstRankSize ? 1 : 1.2,
        fontWeight: AppFont.extraBold,
        color: color,
      ),
    ),
  );
}

/// 학과끼리 순위의 4위부터.
class StudyMajorRows extends StatelessWidget {
  const StudyMajorRows(this.entries, {super.key});

  final Iterable<StudyGroupEntry> entries;

  @override
  Widget build(BuildContext context) => StudyRankRows([
    for (final it in entries)
      StudyRankRow(
        rank: it.rank!,
        name: it.name,
        seconds: it.averageSeconds,
        isMine: it.isMine,
        about: studiedCount(it.studentCount),
      ),
  ]);
}

/// 학년끼리 순위. 막대의 길이는 1위의 평균에 견준 것이다.
class StudyGradeBars extends StatelessWidget {
  const StudyGradeBars(this.entries, {super.key});

  final List<StudyGroupEntry> entries;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s24),
    child: Column(
      spacing: AppSpace.s24,
      children: [for (final it in entries) _row(context, it, it.averageSeconds / entries.first.averageSeconds)],
    ),
  );

  Widget _row(BuildContext context, StudyGroupEntry entry, double portion) {
    final colors = context.colors, textTheme = Theme.of(context).textTheme;
    final color = entry.isMine ? colors.fgBrand : colors.fgNeutral;
    return MergeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s14,
        children: [
          _Rank(entry.rank!, color: color),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpace.s12,
                  children: [
                    Text(entry.name, style: textTheme.titleLarge?.copyWith(color: color)),
                    Text(
                      studyTime(entry.averageSeconds),
                      style: textTheme.bodyLarge?.copyWith(
                        fontWeight: AppFont.bold,
                        color: color,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.s8),
                FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: portion,
                  child: Container(height: _barHeight, color: entry.isMine ? colors.fgBrand : AppColors.bar),
                ),
                const SizedBox(height: AppSpace.s6),
                Text(studiedCount(entry.studentCount), style: textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 우리 학과나 학년이 사람이 모자라 순위에 오르지 못했을 때.
class StudyGroupShort extends StatelessWidget {
  const StudyGroupShort({super.key, required this.by, required this.mine, required this.requiredCount});

  final StudyGroupBy by;
  final StudyGroupEntry mine;
  final int requiredCount;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, AppSpace.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            keepWords(
              mine.studentCount == 0
                  ? '우리 ${by.label}의 첫 기록을 남겨 보세요'
                  : '우리 ${by.asTopic} ${studiedCount(mine.studentCount)}',
            ),
            style: textTheme.bodyLarge,
          ),
          Text(keepWords('$requiredCount명이 되면 순위에 올라가요'), style: textTheme.bodyMedium),
        ],
      ),
    );
  }
}
