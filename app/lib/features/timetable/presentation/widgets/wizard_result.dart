import 'package:flutter/material.dart';

import '../../../../core/theme/app_space.dart';
import '../../../me/presentation/widgets/formats.dart';
import '../../../me/presentation/widgets/timetable_grid.dart';
import '../../domain/entities/wizard.dart';
import 'lecture_button.dart';

/// 마법사가 만든 시간표 하나. 앞뒤 버튼으로 다른 시간표와 견준다.
class WizardResult extends StatelessWidget {
  const WizardResult({super.key, required this.plan, required this.index, required this.total, required this.onMove});

  final WizardPlan plan;
  final int index;
  final int total;
  final ValueChanged<int> onMove;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final facts = [
      ('학점', creditText(plan.credits)),
      ('과목', '${plan.lectures.length}'),
      ('첫 수업', plan.firstClass ?? '없음'),
      ('강의평', plan.rating?.toStringAsFixed(1) ?? '없음'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            LectureButton(
              label: '이전',
              semanticsLabel: '이전 시간표',
              onPressed: index == 0 ? null : () => onMove(index - 1),
            ),
            Semantics(liveRegion: true, child: Text('${index + 1} / $total', style: textTheme.titleLarge)),
            LectureButton(
              label: '다음',
              semanticsLabel: '다음 시간표',
              onPressed: index == total - 1 ? null : () => onMove(index + 1),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s16),
        TimetableGrid(
          courses: [
            for (final lecture in plan.lectures)
              (
                name: lecture.name,
                credits: lecture.credits,
                slots: [
                  for (final slot in lecture.slots)
                    (day: slot.day, start: slot.start, end: slot.end, room: lecture.room.isEmpty ? null : lecture.room),
                ],
              ),
          ],
        ),
        const SizedBox(height: AppSpace.s16),
        const Divider(),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
          child: Row(
            children: [
              for (final (label, value) in facts)
                Expanded(
                  child: MergeSemantics(
                    child: Column(
                      children: [
                        Text(value, style: textTheme.titleLarge),
                        Text(label, style: textTheme.bodySmall),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const Divider(),
        for (final lecture in plan.lectures)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(lecture.name, style: textTheme.bodyLarge),
                Text(
                  '${creditText(lecture.credits)}학점 · ${lecture.section}분반 · '
                  '${lecture.instructor.isEmpty ? '교수 미정' : lecture.instructor}',
                  style: textTheme.bodyMedium,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
