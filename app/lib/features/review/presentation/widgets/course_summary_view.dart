import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../home/presentation/widgets/home_section.dart' show usesLargeText;
import '../../../notice/presentation/widgets/loadable.dart';
import '../../domain/entities/course_review.dart';
import '../providers/review_data_providers.dart';
import 'review_style.dart';
import 'star_row.dart';

const _checkPath = 'M5 12.5l4.5 4.5L19 7.5';

/// 이름과 비율이 놓이는 양옆 칸의 너비, 한 줄의 높이.
const _side = 48.0;
const _line = 22.0;

typedef _Row = ({String label, int count, int percent, bool top});

/// 비율의 분모는 그 항목을 고른 사람 수다. 아무도 고르지 않았으면 빈 목록이다.
List<_Row> _rowsOf<T extends Enum>(Map<T, int> counts, String Function(T value) labelOf) {
  final total = counts.values.fold(0, (sum, it) => sum + it);
  if (total == 0) return const [];
  final most = counts.values.reduce((a, b) => a > b ? a : b);
  return [
    for (final MapEntry(:key, value: count) in counts.entries)
      (label: labelOf(key), count: count, percent: (count / total * 100).round(), top: count == most),
  ];
}

/// 과목 화면 맨 위의 요약: 평균, 점수별 비율, 과제, 조모임, 성적, 출결, 시험. 강의평이 없으면 그리지 않는다.
class CourseSummaryView extends ConsumerWidget {
  const CourseSummaryView(this.course, {super.key});

  final CourseKey course;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Loadable(
    value: ref.watch(courseSummaryProvider(course)),
    onRetry: () => ref.invalidate(courseSummaryProvider(course)),
    errorText: '강의평 요약을 불러오지 못했어요.',
    loading: const Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpace.s16),
      child: Skeleton(height: 140),
    ),
    builder: (found) => found.reviewCount == 0 ? const SizedBox.shrink() : _Summary(found),
  );
}

class _Summary extends StatelessWidget {
  const _Summary(this.summary);

  final CourseSummary summary;

  @override
  Widget build(BuildContext context) {
    final average = summary.average.toStringAsFixed(2);
    return Container(
      padding: const EdgeInsets.only(top: AppSpace.s16, bottom: AppSpace.s28),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.colors.strokeWeak)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            label: '평균 별점 $average점, 강의평 ${summary.reviewCount}개',
            excludeSemantics: true,
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpace.s8,
              children: [
                Text(average, style: reviewText(context, size: AppFont.s22, line: 30, bold: true)),
                StarRow(summary.average, size: 20),
                Text(
                  '(${summary.reviewCount}개)',
                  style: reviewText(context, size: AppFont.s12, line: 16, color: context.colors.fgSubtle),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s8),
          for (final MapEntry(key: score, value: count) in summary.ratings.entries)
            _Score(score, (count / summary.reviewCount * 100).round()),
          _Bars('과제', _rowsOf(summary.workload, (it) => it.label)),
          _Bars('조모임', _rowsOf(summary.teamwork, (it) => it.label)),
          _Bars('성적', _rowsOf(summary.grading, (it) => it.label)),
          _Picks('출결', _rowsOf(summary.attendance, (it) => it.label)),
          _Picks('시험', _rowsOf(summary.exam, (it) => it.label)),
        ],
      ),
    );
  }
}

/// 양옆 칸도 글자 크기를 따라 넓어진다.
double _sideOf(BuildContext context) => MediaQuery.textScalerOf(context).scale(_side);

class _Percent extends StatelessWidget {
  const _Percent(this.percent, {this.on = false, this.bold = false});

  final int percent;
  final bool on;
  final bool bold;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: _sideOf(context),
    child: Text(
      '$percent%',
      textAlign: TextAlign.end,
      style: reviewText(
        context,
        size: AppFont.s12,
        line: _line,
        color: on ? context.colors.fgBrand : context.colors.fgSubtle,
        bold: bold,
      ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
    ),
  );
}

/// 높이가 같은 요약의 한 줄. 낭독기는 [label]을 읽는다.
class _LineRow extends StatelessWidget {
  const _LineRow({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    excludeSemantics: true,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: _line),
      child: child,
    ),
  );
}

/// 한 점수의 별, 막대, 비율.
class _Score extends StatelessWidget {
  const _Score(this.score, this.percent);

  final int score;
  final int percent;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return _LineRow(
      label: '$score점 $percent%',
      child: Row(
        children: [
          SizedBox(
            width: _sideOf(context),
            child: Row(
              spacing: AppSpace.s4,
              children: [
                const StarRow(1, size: 12, count: 1),
                Text(
                  '$score',
                  style: reviewText(context, size: AppFont.s12, line: _line, color: colors.fgSubtle),
                ),
              ],
            ),
          ),
          Expanded(
            child: Container(
              height: 3,
              color: colors.bgNeutralWeak,
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: percent / 100,
                child: ColoredBox(color: colors.fgBrand),
              ),
            ),
          ),
          _Percent(percent, on: percent > 0),
        ],
      ),
    );
  }
}

/// 항목 이름이 왼쪽에, 내용이 오른쪽에 온다. 글자가 크면 이름을 위로 올린다.
class _Item extends StatelessWidget {
  const _Item({required this.title, required this.top, required this.child});

  final String title;
  final double top;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final name = Text(title, style: reviewText(context, line: _line, bold: true));
    return Padding(
      padding: EdgeInsets.only(top: top),
      child: usesLargeText(context)
          ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [name, child])
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: _sideOf(context), child: name),
                Expanded(child: child),
              ],
            ),
    );
  }
}

/// 항목의 비율을 막대로 보인다. 가장 많은 것만 색을 칠한다.
class _Bars extends StatelessWidget {
  const _Bars(this.title, this.rows);

  final String title;
  final List<_Row> rows;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox.shrink();
    final colors = context.colors;
    return _Item(
      title: title,
      top: AppSpace.s20,
      child: Column(
        children: [
          for (final it in rows)
            _LineRow(
              label: '${it.label} ${it.percent}%',
              child: Row(
                children: [
                  Expanded(
                    child: Stack(
                      children: [
                        Positioned.fill(
                          top: 2,
                          bottom: 2,
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: it.percent / 100,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: it.top ? colors.bgBrandWeak : colors.bgNeutralWeak,
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(left: AppSpace.s4),
                          child: Text(
                            it.label,
                            style: reviewText(
                              context,
                              size: AppFont.s12,
                              line: _line,
                              color: it.top ? colors.fgNeutral : colors.fgSubtle,
                              bold: it.top,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _Percent(it.percent, on: it.top, bold: it.top),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// 고른 사람이 있는 것만 많은 순서로 늘어놓고, 가장 많은 것에 표시한다.
class _Picks extends StatelessWidget {
  const _Picks(this.title, this.rows);

  final String title;
  final List<_Row> rows;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox.shrink();
    final colors = context.colors;
    final picked = rows.where((it) => it.count > 0).toList()..sort((a, b) => b.count.compareTo(a.count));
    return _Item(
      title: title,
      top: _line,
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final (index, it) in picked.indexed)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (index > 0)
                  Container(
                    width: 1,
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: AppSpace.s8),
                    color: colors.strokeWeak,
                  ),
                Flexible(
                  child: Text(
                    it.label,
                    style: reviewText(
                      context,
                      size: AppFont.s13,
                      line: _line,
                      color: it.top ? colors.fgNeutral : colors.fgSubtle,
                    ),
                  ),
                ),
                if (it.top) ...[
                  const SizedBox(width: AppSpace.s2),
                  Semantics(
                    label: '가장 많아요',
                    child: LineIcon(_checkPath, size: 13, color: colors.fgBrand),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}
