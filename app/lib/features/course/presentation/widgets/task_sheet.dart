import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/course.dart';
import '../course_labels.dart';

/// 과제나 영상을 누르면 기간을 보이고 집현캠퍼스에서 열게 한다.
Future<void> showTaskSheet(BuildContext context, CourseTask task) => showAppBottomSheet<void>(
  context,
  builder: (sheet) {
    final textTheme = Theme.of(sheet).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s8,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(keepWords(task.title), style: textTheme.titleLarge?.copyWith(fontSize: AppFont.s21)),
                  Text(keepWords(taskAboutText(task)), style: textTheme.bodyMedium?.copyWith(fontSize: AppFont.s16)),
                  Text(taskStateText(task), style: textTheme.bodyMedium?.copyWith(fontSize: AppFont.s16)),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s8),
          AppButton(
            label: '집현캠퍼스에서 열기',
            onPressed: () {
              Navigator.pop(sheet);
              openLink(context, task.url);
            },
          ),
          AppButton(label: '닫기', neutral: true, onPressed: () => Navigator.pop(sheet)),
        ],
      ),
    );
  },
);

/// "과제 · 오늘 23:59까지".
String taskAboutText(CourseTask task) => switch (task.endsAt) {
  null => '${task.kind.label} · 마감이 따로 없어요',
  final at when isToday(at) => '${task.kind.label} · 오늘 ${clockText(at)}까지',
  final at => '${task.kind.label} · ${dueTimeText(at)}까지',
};

/// 냈는지, 얼마나 남았는지.
String taskStateText(CourseTask task) {
  if (task.done == true) return task.kind.doneLabel;
  final at = task.endsAt;
  if (at == null) return '';
  if (!task.isOpen) return '마감됐어요';
  return daysLeft(seoulTime(at)) == 0 ? '오늘까지예요' : dueLeftText(at);
}
