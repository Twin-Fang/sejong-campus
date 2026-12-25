import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../club/domain/entities/club.dart';
import '../../../club/presentation/club_labels.dart';
import '../../../club/presentation/providers/club_data_providers.dart';
import '../../../club/presentation/providers/club_pick_provider.dart';
import '../../../club/presentation/widgets/club_logo.dart';
import 'home_part.dart';

const _maxClubs = 10;
const _logoSize = 64.0;
const _cellWidth = 88.0;

/// 첫 화면의 동아리. 모집하는 곳을 마감이 가까운 순으로 보이고, 없으면 분과를 보인다.
/// 누구나 볼 수 있어 로그인 전([guest])에는 둘 다 보인다.
class CommunityClubs extends ConsumerWidget {
  const CommunityClubs({super.key, required this.guest});

  final bool guest;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(clubListProvider);
    final open = _openOf(async.value ?? const []);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomePartTitle(
          title: '동아리',
          description: async.hasValue ? _description(open.length) : null,
          onTap: () => context.push('/clubs'),
        ),
        HomePart(
          value: async,
          onRetry: () => ref.invalidate(clubListProvider),
          errorText: '동아리를 불러오지 못했어요',
          builder: (clubs) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (open.isNotEmpty)
                HomeRail(
                  spacing: AppSpace.s8,
                  // 칸 가운데에 놓인 첫 로고가 제목과 같은 곳에서 시작한다
                  side: AppSpace.s20 - (_cellWidth - _logoSize) / 2,
                  children: [for (final club in open.take(_maxClubs)) _ClubCell(club)],
                ),
              if (open.isEmpty || guest) _Divisions(clubs),
            ],
          ),
        ),
      ],
    );
  }

  String _description(int openCount) {
    if (guest) return ['로그인하지 않아도 볼 수 있어요', if (openCount > 0) '지금 $openCount곳 모집'].join(' · ');
    return openCount > 0 ? '지금 $openCount곳이 모집하고 있어요' : '모집이 시작되면 여기에 모아 드려요';
  }
}

/// 지금 지원할 수 있는 동아리. 언제든 지원할 수 있는 곳은 뒤에 둔다.
List<ClubSummary> _openOf(List<ClubSummary> clubs) {
  final open = clubs.where((club) => club.recruit?.status == RecruitStatus.open);
  return [
    ...open.where((club) => club.recruit!.endsOn != null).toList()
      ..sort((a, b) => a.recruit!.endsOn!.compareTo(b.recruit!.endsOn!)),
    ...open.where((club) => club.recruit!.endsOn == null),
  ];
}

class _ClubCell extends StatelessWidget {
  const _ClubCell(this.club);

  final ClubSummary club;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final recruit = club.recruit!;
    final isSoon = isClosingSoon(recruit);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => context.push('/clubs/${club.id}'),
          child: SizedBox(
            // 큰 글자에서도 남은 날이 한 줄에 들어가게 넓힌다
            width: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.5).scale(_cellWidth),
            child: Column(
              children: [
                ClubLogo(name: club.name, logo: club.logo, size: _logoSize),
                const SizedBox(height: AppSpace.s8),
                Text(
                  club.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodyLarge?.copyWith(fontSize: AppFont.s15, fontWeight: AppFont.bold),
                ),
                Text(
                  // 칸이 좁아 목록의 글보다 짧게 적는다
                  recruit.endsOn == null ? '언제든 지원' : recruitLabel(recruit),
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: isSoon ? colors.fgBrand : null,
                    fontWeight: isSoon ? AppFont.bold : null,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 분과와 동아리 수. 누르면 찾기 탭이 그 분과를 고른 채 열린다.
class _Divisions extends ConsumerWidget {
  const _Divisions(this.clubs);

  final List<ClubSummary> clubs;

  Future<void> _open(BuildContext context, WidgetRef ref, ClubDivision division) async {
    // 고른 분과는 보는 화면이 없으면 잊으므로, 찾기 탭이 열려 있는 동안 붙들어 둔다
    final pick = ref.listenManual(clubPickProvider, (_, _) {});
    ref.read(clubPickProvider.notifier).pick(division);
    await context.push('/clubs/find');
    pick.close();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s20),
    child: Wrap(
      spacing: AppSpace.s8,
      runSpacing: AppSpace.s8,
      children: [
        for (final division in ClubDivision.values)
          if (clubs.where((club) => club.division == division).length case final count when count > 0)
            AppChip(label: '${division.label} $count', selected: false, onTap: () => _open(context, ref, division)),
      ],
    ),
  );
}
