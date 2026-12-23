import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../domain/entities/academic.dart';
import '../../domain/entities/timetable.dart';

const _hourHeight = 56.0;

/// 요일마다 한 줄인 시간표. 아홉 시부터고, 토요일과 일요일은 수업이 있을 때만 보인다.
class TimetableGrid extends StatelessWidget {
  const TimetableGrid({super.key, required this.courses});

  final List<CurrentCourse> courses;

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
    final to = lessons.fold<double>(from + 1, (last, it) => max(last, hoursOf(it.end))).ceil();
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
                        for (final lesson in lessons)
                          if (lesson.day == day) _block(context, lesson, from),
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

  Widget _block(BuildContext context, Lesson lesson, int from) {
    final textTheme = Theme.of(context).textTheme;
    final start = hoursOf(lesson.start);
    final room = lesson.room;
    return Positioned(
      top: (start - from) * _hourHeight,
      height: max(0, (hoursOf(lesson.end) - start) * _hourHeight - 2),
      left: 1,
      right: 1,
      child: Semantics(
        label: '${lesson.day}요일 ${lesson.name}, ${lesson.start}부터 ${lesson.end}까지 ${room ?? ''}',
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.all(AppSpace.s4),
          clipBehavior: Clip.hardEdge,
          decoration: BoxDecoration(
            color: context.colors.bgBrandWeak,
            borderRadius: BorderRadius.circular(AppRadius.r1),
          ),
          child: Text.rich(
            TextSpan(
              text: lesson.name,
              children: [
                if (room != null)
                  TextSpan(
                    text: '\n$room',
                    style: TextStyle(fontWeight: AppFont.regular, color: context.colors.fgMuted),
                  ),
              ],
            ),
            style: textTheme.labelSmall!.copyWith(fontWeight: AppFont.bold, color: context.colors.fgNeutral),
          ),
        ),
      ),
    );
  }
}
