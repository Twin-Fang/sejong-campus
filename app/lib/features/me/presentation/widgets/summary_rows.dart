import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/format.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../notice/domain/entities/notice.dart';
import '../../domain/entities/academic.dart';
import '../../domain/entities/competency.dart';
import '../../domain/entities/credit.dart';
import 'detail_layout.dart';
import 'formats.dart';
import 'me_view.dart';

const _nextPath = 'M9 6l6 6-6 6';
const _failed = '불러오지 못했어요';

/// 저장한 공지, 내 브레인, 성적, 역량, 커뮤니티 활동, 관심 분야를 한 줄씩. 누르면 자세히 본다.
class SummaryRows extends StatelessWidget {
  const SummaryRows({
    super.key,
    required this.saves,
    required this.academic,
    required this.competency,
    required this.credit,
    required this.claimable,
    required this.onOpen,
    required this.onSaves,
    required this.onKnowledge,
    required this.onCredit,
    required this.onFriends,
  });

  final AsyncValue<List<Notice>> saves;
  final AsyncValue<Academic?> academic;
  final AsyncValue<Competency?> competency;
  final AsyncValue<Credit?> credit;

  /// 미션을 끝내 지금 받을 수 있는 크레딧.
  final int claimable;
  final ValueChanged<MeView> onOpen;
  final VoidCallback onSaves;
  final VoidCallback onKnowledge;
  final VoidCallback onCredit;
  final VoidCallback onFriends;

  @override
  Widget build(BuildContext context) {
    final record = currentOf(academic);
    final result = record?.result;
    final saved = saves.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SummaryLine(
          label: '저장한 공지',
          value: saved == null ? (_isFailed(saves) ? _failed : null) : '${saved.length}건',
          onTap: onSaves,
        ),
        const Divider(),
        SummaryLine(label: '내 브레인', value: '이어진 공지 보기', onTap: onKnowledge),
        const Divider(),
        if (result != null)
          SummaryLine(label: '성적과 졸업 요건', value: gradesAnswer(result), onTap: () => onOpen(MeView.grades))
        else
          SummaryLine(
            label: '성적과 시간표',
            value: record != null ? (record.consented ? '성적 받기' : '동의하고 받기') : (_isFailed(academic) ? _failed : null),
            highlight: record != null,
            onTap: () => onOpen(MeView.grades),
          ),
        const Divider(),
        SummaryLine(label: MeView.finance.title, value: '받은 장학금과 낸 돈 보기', onTap: () => onOpen(MeView.finance)),
        const Divider(),
        _competencyRow(),
        const Divider(),
        SummaryLine(label: '친구', value: '친구와 받은 요청 보기', onTap: onFriends),
        const Divider(),
        SummaryLine(label: MeView.community.title, value: '내가 쓴 글과 댓글', onTap: () => onOpen(MeView.community)),
        const Divider(),
        // 크레딧을 받지 못했으면 줄을 빼 둔다
        if (currentOf(credit) case final credit?) ...[
          SummaryLine(
            label: '크레딧과 미션',
            value: claimable > 0 ? '받을 수 있는 ${commaText(claimable)} 크레딧이 있어요' : '${commaText(credit.balance)}크레딧이 있어요',
            highlight: claimable > 0,
            onTap: onCredit,
          ),
          const Divider(),
        ],
        SummaryLine(label: MeView.account.title, value: '관심 분야, 하고 싶은 일', onTap: () => onOpen(MeView.account)),
      ],
    );
  }

  bool _isFailed(AsyncValue<Object?> async) => async.hasError && !async.isLoading;

  Widget _competencyRow() {
    final found = currentOf(competency);
    final result = found?.result;
    void open() => onOpen(MeView.competency);
    if (result != null) {
      final ranking = result.ranking;
      final value = ranking == null ? '${commaText(result.total)}점을 모았어요' : '회원 가운데 상위 ${ranking.topPercent}%예요';
      return SummaryLine(label: '역량 점수', value: value, onTap: open);
    }
    return SummaryLine(
      label: '역량 점수',
      value: found != null ? (found.consented ? '아직 받지 못했어요' : '동의하고 받기') : (_isFailed(competency) ? _failed : null),
      highlight: found?.consented == false,
      onTap: open,
    );
  }
}

/// [value]가 null이면 받는 중이다. [highlight]는 지금 할 일이 있는 줄이다.
class SummaryLine extends StatelessWidget {
  const SummaryLine({super.key, required this.label, required this.value, required this.onTap, this.highlight = false});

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
