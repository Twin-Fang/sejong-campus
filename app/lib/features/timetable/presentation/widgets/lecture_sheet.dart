import 'package:flutter/material.dart';

import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../me/presentation/widgets/formats.dart';
import '../../domain/entities/timetable.dart';

/// 넣은 강의를 자세히 보인다. "시간표에서 빼기"를 누르면 true다.
Future<bool?> showLectureSheet(BuildContext context, Lecture lecture) => showAppBottomSheet<bool>(
  context,
  builder: (context) {
    final textTheme = Theme.of(context).textTheme;
    final rows = [
      ('학수번호', lecture.courseNumber),
      ('분반', lecture.section),
      ('시간', timeText(lecture.slots)),
      ('강의실', lecture.room.isEmpty ? '미정' : lecture.room),
      ('교수', lecture.instructor.isEmpty ? '미정' : lecture.instructor),
      ('이수', '${lecture.category} · ${creditText(lecture.credits)}학점'),
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s8,
        children: [
          Text(lecture.name, style: textTheme.titleLarge),
          for (final (label, value) in rows)
            MergeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 80, child: Text(label, style: textTheme.bodyMedium)),
                  Expanded(
                    child: Text(value, style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.semibold)),
                  ),
                ],
              ),
            ),
          const SizedBox(height: AppSpace.s4),
          AppButton(label: '시간표에서 빼기', onPressed: () => Navigator.pop(context, true)),
        ],
      ),
    );
  },
);
