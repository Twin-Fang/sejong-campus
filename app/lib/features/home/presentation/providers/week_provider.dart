import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../course/domain/entities/course.dart';
import '../../../course/presentation/course_labels.dart';
import '../../../course/presentation/providers/course_data_providers.dart';
import '../../../me/domain/entities/timetable.dart';
import '../../../me/presentation/providers/current_classes_provider.dart';
import '../../../me/presentation/providers/me_data_providers.dart';
import '../../../notice/domain/entities/notice.dart';
import '../../../notice/domain/entities/notice_detail.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../../saves/presentation/providers/saves_provider.dart';
import 'home_data_providers.dart';

/// 홈의 날짜 띠에 보이는 날의 수. 오늘부터 센다.
const weekLength = 7;

enum WeekItemKind { lesson, deadline, schedule }

/// 하루의 일 하나. [time]은 "13:30"이나 "마감"이고, [noticeId]가 있으면 공지로, [courseId]가 있으면 과목으로 간다.
class WeekItem {
  const WeekItem({
    required this.kind,
    required this.time,
    required this.title,
    required this.detail,
    this.badge = '',
    this.noticeId,
    this.courseId,
    this.isPast = false,
  });

  final WeekItemKind kind;
  final String time;
  final String title;
  final String detail;
  final String badge;
  final String? noticeId;
  final int? courseId;
  final bool isPast;
}

typedef WeekDay = ({DateTime date, List<WeekItem> items});

/// [hasFailed]면 받지 못한 값이 있어 [days]에 빠진 일이 있을 수 있다.
typedef Week = ({List<WeekDay> days, bool isLoading, bool hasFailed});

/// 오늘부터 7일의 수업, 마감, 학사일정.
final weekProvider = Provider.autoDispose<Week>((ref) {
  // "20분 뒤"가 화면을 켜 둔 동안에도 맞게 1분마다 다시 센다
  final timer = Timer(const Duration(minutes: 1), ref.invalidateSelf);
  ref.onDispose(timer.cancel);

  final schedule = ref.watch(scheduleProvider);
  final academic = ref.watch(academicProvider);
  final main = ref.watch(mainClassesProvider);
  final saves = ref.watch(savesProvider);
  final recommendations = ref.watch(recommendationsProvider);
  final tasks = ref.watch(courseDeadlinesProvider);
  final sources = <AsyncValue<Object?>>[schedule, academic, main, saves, recommendations, tasks];

  final now = seoulNow();
  final events = schedule.value ?? const [];
  final calendar = <CalendarRow>[
    for (final event in events) (title: event.title, from: event.from.toIso8601String().substring(0, 10)),
  ];
  final courses = ref.watch(currentClassesProvider)?.courses ?? const [];
  final saved = [
    for (final notice in (saves.isReloading ? null : saves.value) ?? const <Notice>[])
      if (notice.status == NoticeStatus.current) notice,
  ];
  final savedIds = {for (final notice in saved) notice.id};
  // 확인이 필요한 공지에는 다른 학과의 글도 섞여 있어 지원할 수 있는 것만 넣는다
  final eligible = [
    for (final row in (recommendations.isReloading ? null : recommendations.value) ?? const [])
      if (row.verdict == Verdict.eligible && !savedIds.contains(row.notice.id)) row.notice as Notice,
  ];

  final dues = groupDues((tasks.isReloading ? null : tasks.value) ?? const []);

  WeekDay dayAt(int offset) {
    final date = DateTime(now.year, now.month, now.day + offset);
    final day = weekdayNames[date.weekday % 7];
    return (
      date: date,
      items: [
        if (!onVacation(calendar, date))
          for (final lesson in lessonsOf(courses))
            if (lesson.day == day) _lessonItem(lesson, offset == 0 ? now : null),
        for (final notice in saved)
          if (_isOn(notice.applyEnd, date)) _deadlineItem(notice, '저장한 공지', isToday: offset == 0),
        for (final notice in eligible)
          if (_isOn(notice.applyEnd, date)) _deadlineItem(notice, '지원할 수 있어요', isToday: offset == 0),
        for (final due in dues)
          if (_isOn(seoulTime(due.endsAt), date))
            WeekItem(
              kind: WeekItemKind.deadline,
              time: clockText(due.endsAt),
              title: dueTitle(due),
              detail: due.task.courseName,
              badge: leftLabel(seoulTime(due.endsAt)),
              courseId: due.task.courseId,
            ),
        for (final event in events)
          if (_isOn(event.to, date) && event.title.contains('신청'))
            WeekItem(
              kind: WeekItemKind.deadline,
              time: '마감',
              title: event.title,
              detail: '학사일정',
              badge: leftLabel(event.to),
            )
          else if (_isOn(event.from, date) || _isOn(event.to, date))
            WeekItem(
              kind: WeekItemKind.schedule,
              time: event.from == event.to ? '종일' : (_isOn(event.from, date) ? '시작' : '끝'),
              title: event.title,
              detail: '학사일정',
            ),
        // 숫자가 한글보다 앞이라 시각이 있는 것이 먼저 온다
      ]..sort((a, b) => a.time.compareTo(b.time)),
    );
  }

  return (
    days: [for (var offset = 0; offset < weekLength; offset++) dayAt(offset)],
    isLoading: sources.any((source) => source.isReloading || (source.isLoading && !source.hasValue)),
    hasFailed: sources.any((source) => source.hasError),
  );
});

bool _isOn(DateTime? at, DateTime date) =>
    at != null && at.year == date.year && at.month == date.month && at.day == date.day;

/// [now]는 오늘 수업일 때만 있다.
WeekItem _lessonItem(Lesson lesson, DateTime? now) {
  final clock = now == null ? null : now.hour + now.minute / 60;
  final isPast = clock != null && hoursOf(lesson.end) <= clock;
  final minutes = clock == null ? null : ((hoursOf(lesson.start) - clock) * 60).round();
  return WeekItem(
    kind: WeekItemKind.lesson,
    time: lesson.start,
    title: lesson.name,
    detail: lesson.room ?? '강의실이 아직 없어요',
    isPast: isPast,
    badge: switch (minutes) {
      null => '',
      _ when isPast => '끝났어요',
      <= 0 => '지금',
      < 60 => '$minutes분 뒤',
      _ => '',
    },
  );
}

WeekItem _deadlineItem(Notice notice, String detail, {required bool isToday}) {
  final time = notice.applyEndTime;
  final isPast = isToday && time != null && closesIn(time).isEmpty;
  return WeekItem(
    kind: WeekItemKind.deadline,
    time: time ?? '마감',
    title: notice.title,
    detail: detail,
    badge: isPast ? '마감됐어요' : leftLabel(notice.applyEnd),
    noticeId: notice.id,
    isPast: isPast,
  );
}
