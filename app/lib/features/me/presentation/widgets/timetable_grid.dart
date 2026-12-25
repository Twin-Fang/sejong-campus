import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../domain/entities/academic.dart';
import '../../domain/entities/timetable.dart';

// 시간표를 짤 때는 칸에 적는 것이 많아 더 크게 그린다
const _hourHeight = 56.0;
const _editingHourHeight = 66.0;
const _dayWidth = 34.0;
const _dayHeight = 30.0;

/// 시간표를 짤 때 과목마다 더하는 것. [code]는 학수번호와 분반, [notes]는 과목명 아래에 한 줄씩 적을 글이고,
/// [isPreview]는 아직 넣지 않은 강의다.
typedef LessonMark = ({String code, List<String> notes, bool isPreview, VoidCallback? onTap});

/// 요일마다 한 줄인 시간표. 아홉 시부터고, 토요일과 일요일은 수업이 있을 때만 보인다.
class TimetableGrid extends StatelessWidget {
  const TimetableGrid({super.key, required this.courses, this.marks, this.until, this.showsNow = false});

  final List<CurrentCourse> courses;

  /// [courses]와 차례가 같다. 있으면 비어 있어도 여섯 시간을 그린다.
  final List<LessonMark>? marks;

  /// 있으면 적어도 이 시각까지 그린다. 수업을 하나씩 더해 보일 때 높이가 그대로다.
  final int? until;

  /// 지금 듣는 학기면 오늘과 지금 시각을 표시한다.
  final bool showsNow;

  @override
  Widget build(BuildContext context) {
    final lessons = lessonsOf(courses);
    final days = [
      '월',
      '화',
      '수',
      '목',
      '금',
      ...['토', '일'].where((day) => lessons.any((it) => it.day == day)),
    ];
    final from = lessons.fold<double>(9, (first, it) => min(first, hoursOf(it.start))).floor();
    final to = lessons
        .fold<double>(
          max(from + (marks == null ? 1 : 6), until ?? 0).toDouble(),
          (last, it) => max(last, hoursOf(it.end)),
        )
        .ceil();
    final small = Theme.of(context).textTheme.labelSmall!.copyWith(color: context.colors.fgSubtle);
    final hourHeight = marks == null ? _hourHeight : _editingHourHeight;
    final height = (to - from) * hourHeight;
    final now = DateTime.now();
    final clock = now.hour + now.minute / 60;
    final today = showsNow ? '월화수목금토일'[now.weekday - 1] : null;
    final colors = context.colors;
    // 칸의 크기가 정해진 그림이라 글자는 조금만 키운다. 화면 낭독기는 수업마다 전부 읽는다
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: SizedBox(
              width: 22,
              child: Column(
                children: [
                  const SizedBox(height: _dayHeight + AppSpace.s8),
                  SizedBox(
                    height: height,
                    child: Stack(
                      children: [
                        for (var hour = from; hour < to; hour++)
                          Positioned(
                            top: (hour - from) * hourHeight,
                            left: 0,
                            child: Text('$hour', style: small),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          for (final day in days)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: _dayWidth,
                      height: _dayHeight,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: day == today ? colors.fgBrand : null,
                        borderRadius: BorderRadius.circular(AppRadius.r2),
                      ),
                      child: Text(
                        day,
                        semanticsLabel: day == today ? '$day, 오늘' : null,
                        style: small.copyWith(
                          color: day == today ? AppColors.onSolid : colors.fgMuted,
                          fontSize: AppFont.s14,
                          fontWeight: AppFont.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpace.s8),
                  SizedBox(
                    height: height,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        for (var hour = 0; hour < to - from; hour++)
                          Positioned(
                            top: hour * hourHeight,
                            left: 0,
                            right: 0,
                            child: Divider(height: 1, color: colors.strokeWeak.withValues(alpha: .07)),
                          ),
                        for (final (index, course) in courses.indexed)
                          for (final lesson in lessonsOf([course]))
                            if (lesson.day == day) _block(context, lesson, from, hourHeight, index, marks?[index]),
                        if (day == today && clock > from && clock < to)
                          Positioned(
                            top: (clock - from) * hourHeight,
                            left: 0,
                            right: 0,
                            child: IgnorePointer(child: Container(height: 2, color: colors.fgBrand)),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _block(BuildContext context, Lesson lesson, int from, double hourHeight, int index, LessonMark? mark) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final start = hoursOf(lesson.start);
    final room = lesson.room;
    final notes = mark?.notes ?? [?room];
    final isPreview = mark?.isPreview ?? false;
    return Positioned(
      key: mark == null ? null : ValueKey((lesson, mark.code)),
      top: (start - from) * hourHeight + 1,
      height: max(0, (hoursOf(lesson.end) - start) * hourHeight - 3),
      left: 2,
      right: 2,
      child: _Revealed(
        isOn: isPreview,
        child: Semantics(
          button: mark?.onTap != null,
          onTap: mark?.onTap,
          label:
              '${lesson.day}요일 ${lesson.name}, ${mark == null ? '' : '${mark.code}, '}${lesson.start}부터 ${lesson.end}까지 ${room ?? ''}',
          excludeSemantics: true,
          child: GestureDetector(
            onTap: mark?.onTap,
            child: Container(
              padding: const EdgeInsets.fromLTRB(AppSpace.s6, AppSpace.s6, AppSpace.s2, 0),
              clipBehavior: Clip.hardEdge,
              decoration: BoxDecoration(
                color: isPreview ? colors.bgBrandWeak : colors.lessonTones[index % colors.lessonTones.length],
                border: isPreview ? Border.all(color: colors.fgBrand, width: 2) : null,
                borderRadius: BorderRadius.circular(AppRadius.r2),
              ),
              child: Text.rich(
                TextSpan(
                  text: lesson.name,
                  children: [
                    for (final note in notes)
                      TextSpan(
                        text: '\n$note',
                        style: TextStyle(fontWeight: AppFont.regular, color: colors.fgMuted),
                      ),
                  ],
                ),
                style: textTheme.labelSmall!.copyWith(
                  fontWeight: AppFont.bold,
                  color: isPreview ? colors.fgBrand : colors.lessonInks[index % colors.lessonInks.length],
                  height: 1.25,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 켜져 있으면 처음 그릴 때 보이는 자리로 스크롤한다. 강의 찾기가 시간표의 아래쪽을 덮기 때문이다.
class _Revealed extends StatefulWidget {
  const _Revealed({required this.isOn, required this.child});

  final bool isOn;
  final Widget child;

  @override
  State<_Revealed> createState() => _RevealedState();
}

class _RevealedState extends State<_Revealed> {
  @override
  void initState() {
    super.initState();
    if (!widget.isOn) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Scrollable.ensureVisible(context, alignment: .5, duration: AppMotion.of(context, AppMotion.normal));
      }
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
