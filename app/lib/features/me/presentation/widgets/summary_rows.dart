import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../notice/domain/entities/notice.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/academic.dart';
import '../../domain/entities/competency.dart';
import '../../domain/entities/timetable.dart';
import 'detail_layout.dart';
import 'formats.dart';
import 'me_view.dart';

const _nextPath = 'M9 6l6 6-6 6';
const _failed = '불러오지 못했어요';

/// 저장한 공지, 다음 수업, 성적, 역량, 커뮤니티 활동, 프로필을 한 줄씩. 누르면 자세히 본다.
class SummaryRows extends StatelessWidget {
  const SummaryRows({
    super.key,
    required this.saves,
    required this.academic,
    required this.competency,
    required this.calendar,
    required this.onOpen,
    required this.onSaves,
  });

  final AsyncValue<List<Notice>> saves;
  final AsyncValue<Academic?> academic;
  final AsyncValue<Competency?> competency;
  final List<CalendarRow>? calendar;
  final ValueChanged<MeView> onOpen;
  final VoidCallback onSaves;

  @override
  Widget build(BuildContext context) {
    final record = currentOf(academic);
    final result = record?.result;
    final calendar = this.calendar;
    final saved = saves.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Line(
          label: '저장한 공지',
          value: saved == null ? (_isFailed(saves) ? _failed : null) : '${saved.length}건',
          onTap: onSaves,
        ),
        const Divider(),
        if (result != null && calendar != null) ...[_classRow(result, calendar), const Divider()],
        if (result != null)
          _Line(label: '성적과 졸업 요건', value: '평균 ${gradeText(result.averageGrade)}', onTap: () => onOpen(MeView.grades))
        else
          _Line(
            label: '성적과 시간표',
            value: record != null ? (record.consented ? '성적 받기' : '동의하고 받기') : (_isFailed(academic) ? _failed : null),
            highlight: record != null,
            onTap: () => onOpen(MeView.grades),
          ),
        const Divider(),
        _competencyRow(),
        const Divider(),
        _Line(label: '커뮤니티 활동', value: '내가 쓴 글과 댓글', onTap: () => onOpen(MeView.community)),
        const Divider(),
        _Line(label: '프로필', value: '학적, 관심 분야', onTap: () => onOpen(MeView.account)),
      ],
    );
  }

  bool _isFailed(AsyncValue<Object?> async) => async.hasError && !async.isLoading;

  Widget _classRow(AcademicResult result, List<CalendarRow> calendar) {
    final now = seoulNow();
    final vacation = onVacation(calendar, now);
    final next = vacation ? null : nextClass(result.currentCourses, now);
    void open() => onOpen(MeView.time);
    if (next == null) {
      return _Line(label: vacation ? '방학이에요' : '시간표', value: '${result.currentTerm.name} 시간표', onTap: open);
    }
    final lesson = next.lesson;
    final day = next.today ? '' : '${lesson.day}요일 ';
    final value = ['$day${lesson.start}', lesson.name, ?lesson.room].join(' ');
    return _Line(label: next.label, value: value, onTap: open);
  }

  Widget _competencyRow() {
    final found = currentOf(competency);
    final result = found?.result;
    void open() => onOpen(MeView.competency);
    if (result != null) {
      final ranking = result.ranking;
      final value = ranking == null ? '${commaText(result.total)}점' : '상위 ${ranking.topPercent}%';
      return _Line(label: '역량 점수', value: value, onTap: open);
    }
    return _Line(
      label: '역량 점수',
      value: found != null ? (found.consented ? '아직 받지 못했어요' : '동의하고 받기') : (_isFailed(competency) ? _failed : null),
      highlight: found?.consented == false,
      onTap: open,
    );
  }
}

/// [value]가 null이면 받는 중이다. [highlight]는 지금 할 일이 있는 줄이다.
class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value, required this.onTap, this.highlight = false});

  final String label;
  final String? value;
  final VoidCallback onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final value = this.value;
    return MergeSemantics(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s16),
          child: Row(
            spacing: AppSpace.s12,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpace.s2,
                  children: [
                    Text(label, style: textTheme.bodyMedium),
                    if (value == null)
                      const Skeleton(width: 120, height: 20)
                    else
                      Text(value, style: textTheme.titleLarge?.copyWith(color: highlight ? colors.fgBrand : null)),
                  ],
                ),
              ),
              LineIcon(_nextPath, size: 20, color: colors.fgSubtle),
            ],
          ),
        ),
      ),
    );
  }
}
