import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../domain/entities/academic.dart';
import '../../domain/entities/timetable.dart';

const _hourHeight = 56.0;

/// 시간표를 짤 때 과목마다 더하는 것. [code]는 학수번호와 분반이고, [isPreview]는 아직 넣지 않은 강의다.
typedef LessonMark = ({String code, int tone, bool isPreview, VoidCallback? onTap});

/// 요일마다 한 줄인 시간표. 아홉 시부터고, 토요일과 일요일은 수업이 있을 때만 보인다.
class TimetableGrid extends StatelessWidget {
  const TimetableGrid({super.key, required this.courses, this.marks, this.until});

  final List<CurrentCourse> courses;

  /// [courses]와 차례가 같다. 있으면 비어 있어도 여섯 시간을 그린다.
  final List<LessonMark>? marks;

  /// 있으면 적어도 이 시각까지 그린다. 수업을 하나씩 더해 보일 때 높이가 그대로다.
  final int? until;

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
    final height = (to - from) * _hourHeight;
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
                  Text(' ', style: small),
                  SizedBox(
                    height: height,
                    child: Stack(
                      children: [
                        for (var hour = from; hour < to; hour++)
                          Positioned(
                            top: (hour - from) * _hourHeight,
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
                  Text(day, textAlign: TextAlign.center, style: small),
                  Container(
                    height: height,
                    decoration: BoxDecoration(
                      border: Border(left: BorderSide(color: context.colors.strokeWeak)),
                    ),
                    child: Stack(
                      children: [
                        if (marks != null)
                          for (var hour = 0; hour < to - from; hour++)
                            Positioned(top: hour * _hourHeight, left: 0, right: 0, child: const Divider(height: 1)),
                        for (final (index, course) in courses.indexed)
                          for (final lesson in lessonsOf([course]))
                            if (lesson.day == day) _block(context, lesson, from, marks?[index]),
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

  Widget _block(BuildContext context, Lesson lesson, int from, LessonMark? mark) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final start = hoursOf(lesson.start);
    final room = lesson.room;
    return Positioned(
      key: mark == null ? null : ValueKey((lesson, mark.code)),
      top: (start - from) * _hourHeight,
      height: max(0, (hoursOf(lesson.end) - start) * _hourHeight - 2),
      left: 1,
      right: 1,
      child: _Revealed(
        isOn: mark?.isPreview ?? false,
        child: Semantics(
          button: mark?.onTap != null,
          onTap: mark?.onTap,
          label:
              '${lesson.day}요일 ${lesson.name}, ${mark == null ? '' : '${mark.code.replaceAll('\n', ' ')}, '}${lesson.start}부터 ${lesson.end}까지 ${room ?? ''}',
          excludeSemantics: true,
          child: GestureDetector(
            onTap: mark?.onTap,
            child: Container(
              padding: mark == null
                  ? const EdgeInsets.all(AppSpace.s4)
                  : const EdgeInsets.symmetric(horizontal: AppSpace.s4, vertical: AppSpace.s2),
              clipBehavior: Clip.hardEdge,
              decoration: BoxDecoration(
                color: mark == null || mark.isPreview
                    ? colors.bgBrandWeak
                    : colors.lessonTones[mark.tone % colors.lessonTones.length],
                border: mark?.isPreview ?? false ? Border.all(color: colors.fgBrand, width: 2) : null,
                borderRadius: BorderRadius.circular(AppRadius.r1),
              ),
              child: Text.rich(
                TextSpan(
                  text: lesson.name,
                  children: [
                    if (mark != null)
                      TextSpan(
                        text: '\n${mark.code}',
                        style: const TextStyle(fontWeight: AppFont.semibold),
                      ),
                    if (room != null)
                      TextSpan(
                        text: '\n$room',
                        style: TextStyle(fontWeight: AppFont.regular, color: context.colors.fgMuted),
                      ),
                  ],
                ),
                style: textTheme.labelSmall!.copyWith(
                  fontWeight: AppFont.bold,
                  color: colors.fgNeutral,
                  height: mark == null ? null : 1.2,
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
