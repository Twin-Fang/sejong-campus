import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/state_label.dart';
import '../../domain/registration.dart';
import 'subject_row.dart';

String _seconds(double value) => '${value.toStringAsFixed(1)}초';

/// 연습 결과: 몇 과목을 잡았는지, 어디에서 시간이 걸렸는지, 다음에 무엇을 줄이면 좋을지.
class ResultView extends StatelessWidget {
  const ResultView({
    super.key,
    required this.subjects,
    required this.result,
    required this.onAgain,
    required this.onLeave,
  });

  final List<Subject> subjects;
  final PracticeResult result;
  final VoidCallback onAgain;
  final VoidCallback onLeave;

  // 성공한 시도가 있으면 그것, 없으면 마지막 시도다. 끝난 연습에는 과목마다 시도가 있다
  Attempt _lastOf(Subject subject) {
    final tries = result.attempts.where((it) => it.key == subject.lecture.key);
    return tries.where((it) => it.outcome == Outcome.success).firstOrNull ?? tries.last;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    final rows = [for (final subject in subjects) (subject: subject, last: _lastOf(subject))];
    final got = rows.where((row) => row.last.outcome == Outcome.success).length;
    final wrong = result.attempts.where((it) => it.outcome == Outcome.wrongCode).length;
    return ListView(
      padding: const EdgeInsets.all(AppSpace.s20),
      children: [
        const Align(alignment: Alignment.centerLeft, child: StateLabel('연습 결과', active: true)),
        const SizedBox(height: AppSpace.s8),
        Text(keepWords('${subjects.length}과목 가운데 $got과목을 신청했어요'), style: textTheme.headlineMedium),
        const SizedBox(height: AppSpace.s8),
        Text(keepWords(adviceOf(result)), style: textTheme.bodyMedium),
        const SizedBox(height: AppSpace.s24),
        Wrap(
          spacing: AppSpace.s32,
          runSpacing: AppSpace.s20,
          children: [
            for (final (label, value) in [
              ('전체 시간', _seconds(result.finishedAt)),
              ('검색 누르기', _seconds(result.searchedAt)),
              ('대기', _seconds(result.waited)),
              ('재조회', _seconds(result.refreshed)),
              ('코드 틀림', '$wrong번'),
            ])
              MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: textTheme.bodyMedium),
                    Text(value, style: textTheme.headlineSmall),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.s32),
        Text('과목별 결과', style: textTheme.titleLarge),
        for (final (index, (:subject, :last)) in rows.indexed) ...[
          if (index > 0) const Divider(),
          SubjectRow(
            lecture: subject.lecture,
            detail:
                '${_seconds(last.endedAt)}에 ${last.outcome == Outcome.success ? '신청했어요' : '눌렀어요'}. '
                '자리는 ${_seconds(subject.closesAt)}에 찼어요.',
            trailing: last.outcome == Outcome.success
                ? OutcomeLabel('성공', color: colors.fgBrand)
                : OutcomeLabel('마감', color: colors.fgMuted),
          ),
        ],
        const SizedBox(height: AppSpace.s24),
        AppButton(label: '다시 연습하기', onPressed: onAgain),
        const SizedBox(height: AppSpace.s8),
        Wrap(
          spacing: AppSpace.s16,
          children: [
            AppLinkButton(label: '다른 과목으로 연습하기', onPressed: onLeave),
            AppLinkButton(label: '시간표 짜기', arrow: true, onPressed: () => context.push('/timetable')),
          ],
        ),
      ],
    );
  }
}
