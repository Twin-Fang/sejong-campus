import 'package:flutter/material.dart';

import '../../../../core/theme/app_space.dart';
import '../../../me/presentation/widgets/formats.dart';
import '../../../timetable/domain/entities/timetable.dart';

String lectureText(Lecture lecture) => '${lecture.category} · ${creditText(lecture.credits)}학점 · ${lecture.section}분반';

/// 과목 한 줄. 오른쪽에 신청 버튼이나 결과를 둔다.
class SubjectRow extends StatelessWidget {
  const SubjectRow({super.key, required this.lecture, this.detail, this.trailing});

  final Lecture lecture;

  /// 과목 이름 아래의 글. 없으면 이수 구분과 학점, 분반을 보인다.
  final String? detail;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
      child: Row(
        spacing: AppSpace.s12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(lecture.name, style: textTheme.bodyLarge),
                Text(detail ?? lectureText(lecture), style: textTheme.bodyMedium),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// 과목의 결과("성공", "마감").
class OutcomeLabel extends StatelessWidget {
  const OutcomeLabel(this.label, {super.key, this.color});

  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) =>
      Text(label, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color));
}
