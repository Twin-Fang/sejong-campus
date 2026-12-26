import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../domain/entities/club.dart';
import '../../domain/entities/club_event_form.dart';
import '../../domain/entities/club_office.dart';
import 'event_photo.dart';

/// 지원서와 참석 신청서의 질문과 답. [photoKeyOf]는 사진으로 받은 답을 여는 법이다.
class RecruitAnswers extends StatelessWidget {
  const RecruitAnswers(this.answers, {super.key, this.photoKeyOf});

  final List<RecruitAnswered> answers;
  final EventPhotoKey Function(String fileId)? photoKeyOf;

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
                  if ((photoKeyOf, values.firstOrNull) case (final keyOf?, final fileId?)
                      when question.kind == RecruitQuestionKind.photo)
                    EventPhoto(photoKey: keyOf(fileId), name: '올린 사진', height: 140)
                  else
                    Text(keepWords(values.isEmpty ? '답하지 않았어요' : values.join(', ')), style: textTheme.bodyLarge),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
