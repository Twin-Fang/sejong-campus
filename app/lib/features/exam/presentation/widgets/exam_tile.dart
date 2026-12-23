import 'package:flutter/material.dart';

import '../../../../core/theme/app_space.dart';
import '../../domain/entities/exam.dart';

/// 자료 한 줄. [note]는 판매 상태처럼 화면마다 다른 셋째 줄이다.
class ExamTile extends StatelessWidget {
  const ExamTile({super.key, required this.exam, required this.onTap, this.note});

  final Exam exam;
  final String? note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s16),
        child: Row(
          spacing: AppSpace.s12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.s4,
                children: [
                  Text(exam.courseName, style: textTheme.bodyLarge),
                  Text('${exam.instructor} 교수님 · ${exam.termName}', style: textTheme.bodyMedium),
                  if (note case final note?) Text(note, style: textTheme.bodyMedium),
                ],
              ),
            ),
            Text(exam.kind.label, style: textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}
