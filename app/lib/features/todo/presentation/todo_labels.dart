import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_haptics.dart';
import '../../community/presentation/community_labels.dart';
import '../../course/domain/entities/course.dart';
import '../../course/presentation/course_labels.dart';
import '../../notice/presentation/notice_labels.dart';
import '../domain/entities/todo.dart';
import 'providers/todo_data_providers.dart';
import 'todo_dates.dart';

const plusPath = 'M12 5v14M5 12h14';
const calendarPath =
    'M6 6h12a1.500 1.500 0 0 1 1.500 1.500v10A1.500 1.500 0 0 1 18 19H6a1.500 1.500 0 0 1-1.500-1.500v-10A1.500 1.500 0 0 1 6 6ZM8.500 4v4M15.500 4v4M4.500 11h15';

/// 분류의 색. 번호는 웹과 같다.
const toneNames = ['빨강', '파랑', '초록', '노랑', '보라'];

/// 과제와 약속에 쓰는 색 번호.
const deadlineTone = 0;

/// 과제나 영상 아래의 글: "데이터구조 · 오늘 23:59까지 · 제출하면 체크해 드려요". [due]만 색으로 짚는다.
({String course, String? due, bool isPast, String? hint}) taskAbout(CourseTask task) {
  final isVideo = task.kind == CourseTaskKind.video;
  if (task.done == true) return (course: task.courseName, due: null, isPast: false, hint: task.kind.doneLabel);
  final at = task.endsAt;
  final isPast = at != null && at.isBefore(DateTime.now());
  return (
    course: task.courseName,
    due: at == null
        ? null
        : isPast
        ? '${clockText(at)}에 마감됐어요'
        : '${isToday(at) ? '오늘 ' : ''}${clockText(at)}까지',
    isPast: isPast,
    hint: task.done == null
        ? '집현캠퍼스에서 확인해 주세요'
        : isVideo
        ? '다 보면 체크해 드려요'
        : '제출하면 체크해 드려요',
  );
}

/// "매일 · 친구 2명이 응원했어요".
String todoAbout(Todo todo) => [
  if (todo.repeatDays.isNotEmpty) repeatLabel(todo.repeatDays),
  if (todo.cheerCount > 0) '친구 ${todo.cheerCount}명이 응원했어요',
].join(' · ');

/// 체크하거나 푼다. 저장하지 못하면 되돌리고 까닭을 띄운다.
Future<void> toggleTodo(BuildContext context, WidgetRef ref, String day, Todo todo) {
  AppHaptics.select();
  return attempt(context, () => ref.read(todoDayProvider(day).notifier).toggle(todo));
}
