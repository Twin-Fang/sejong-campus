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
import '../../domain/entities/credit.dart';
import '../../domain/entities/timetable.dart';
import 'detail_layout.dart';
import 'formats.dart';
import 'me_view.dart';

const _nextPath = 'M9 6l6 6-6 6';
const _failed = '불러오지 못했어요';

/// 저장한 공지, 다음 수업, 성적, 역량, 커뮤니티 활동, 관심 분야를 한 줄씩. 누르면 자세히 본다.
class SummaryRows extends StatelessWidget {
  const SummaryRows({
    super.key,
    required this.saves,
    required this.academic,
    required this.competency,
    required this.calendar,
    required this.credit,
    required this.onOpen,
    required this.onSaves,
    required this.onCredit,
  });

  final AsyncValue<List<Notice>> saves;
  final AsyncValue<Academic?> academic;
  final AsyncValue<Competency?> competency;
  final List<CalendarRow>? calendar;
  final AsyncValue<Credit?> credit;
  final ValueChanged<MeView> onOpen;
  final VoidCallback onSaves;
  final VoidCallback onCredit;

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
          _Line(label: '성적과 졸업 요건', value: _gradesAnswer(result), onTap: () => onOpen(MeView.grades))
        else
          _Line(
            label: '성적과 시간표',
            value: record != null ? (record.consented ? '성적 받기' : '동의하고 받기') : (_isFailed(academic) ? _failed : null),
            highlight: record != null,
            onTap: () => onOpen(MeView.grades),
          ),
        const Divider(),
        _Line(label: MeView.finance.title, value: '받은 장학금과 낸 돈 보기', onTap: () => onOpen(MeView.finance)),
        const Divider(),
        _competencyRow(),
        const Divider(),
        _Line(label: MeView.community.title, value: '내가 쓴 글과 댓글', onTap: () => onOpen(MeView.community)),
        const Divider(),
        // 크레딧을 받지 못했으면 줄을 빼 둔다
        if (currentOf(credit) case final credit?) ...[
          _Line(label: '크레딧', value: '${commaText(credit.balance)}크레딧이 있어요', onTap: onCredit),
          const Divider(),
        ],
        _Line(label: MeView.account.title, value: '하고 싶은 일, 크레딧', onTap: () => onOpen(MeView.account)),
      ],
    );
  }

  String _gradesAnswer(AcademicResult result) {
    final total = result.graduation?.credits.where((credit) => credit.name == '총학점').firstOrNull;
    if (total != null) return total.lacking > 0 ? '졸업까지 ${creditText(total.lacking)}학점 남았어요' : '졸업 학점을 다 채웠어요';
    return result.averageGrade == null ? '아직 나온 성적이 없어요' : '평균 평점은 ${gradeText(result.averageGrade)}점이에요';
  }

  bool _isFailed(AsyncValue<Object?> async) => async.hasError && !async.isLoading;

  Widget _classRow(AcademicResult result, List<CalendarRow> calendar) {
    final now = seoulNow();
    final vacation = onVacation(calendar, now);
    final next = vacation ? null : nextClass(result.currentCourses, now);
    void open() => onOpen(MeView.time);
    if (next == null) {
      return _Line(label: vacation ? '방학이에요' : '시간표', value: '${result.currentTerm.name} 수업을 볼 수 있어요', onTap: open);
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
      final value = ranking == null ? '${commaText(result.total)}점을 모았어요' : '회원 가운데 상위 ${ranking.topPercent}%예요';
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
