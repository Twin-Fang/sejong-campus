import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../domain/entities/club_office.dart';

/// 지원서의 질문과 답.
class RecruitAnswers extends StatelessWidget {
  const RecruitAnswers(this.answers, {super.key});

  final List<RecruitAnswered> answers;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (:question, :values) in answers)
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.s2,
                children: [
                  Text(keepWords(question.content), style: textTheme.bodyMedium),
                  Text(keepWords(values.isEmpty ? '답하지 않았어요' : values.join(', ')), style: textTheme.bodyLarge),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
