import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/search_text.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../domain/entities/club.dart';
import '../providers/club_pick_provider.dart';
import '../widgets/club_row.dart';
import '../widgets/clubs_view.dart';

enum _KindTab {
  all('전체', ClubKind.values),
  central('중앙', [ClubKind.central]),
  certified('정인준·가인준', [ClubKind.certified, ClubKind.provisional]),
  small('소모임', [ClubKind.smallGroup]);

  const _KindTab(this.label, this.kinds);

  final String label;
  final List<ClubKind> kinds;
}

/// 이름, 구분, 분과로 모든 동아리를 찾는다.
class ClubFindPage extends ConsumerWidget {
  const ClubFindPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pick = ref.watch(clubPickProvider);
    // 홈에서 분과를 고를 때마다 앞의 검색과 구분, 스크롤 자리를 버리고 새로 시작한다
    return _ClubFinder(key: ObjectKey(pick), division: pick.division);
  }
}

class _ClubFinder extends StatefulWidget {
  const _ClubFinder({super.key, required this.division});

  final ClubDivision? division;

  @override
  State<_ClubFinder> createState() => _ClubFinderState();
}

class _ClubFinderState extends State<_ClubFinder> {
  late ClubDivision? _division = widget.division;
  _KindTab _kind = _KindTab.all;
  String _query = '';

  @override
  Widget build(BuildContext context) => ClubsView(skeletonHeader: const [SkeletonFilter()], children: _content);

  List<Widget> _content(List<ClubSummary> clubs) {
    final textTheme = Theme.of(context).textTheme;
    final matches = searchMatcher(_query);
    final shown = [
      for (final club in clubs)
        if ((_division == null || club.division == _division) &&
            _kind.kinds.contains(club.kind) &&
            matches([club.name, club.activity, club.summary ?? '']))
          club,
    ];
    bool isOpen(ClubSummary club) => club.recruit?.status == RecruitStatus.open;
    return [
      AppTextField(
        hint: '동아리 이름이나 하는 일',
        textInputAction: TextInputAction.search,
        onChanged: (text) => setState(() => _query = text),
      ),
      const SizedBox(height: AppSpace.s8),
      AppLineTabs(
        options: [for (final tab in _KindTab.values) (tab, tab.label)],
        selected: _kind,
        onSelect: (tab) => setState(() => _kind = tab),
      ),
      const SizedBox(height: AppSpace.s16),
      Wrap(
        spacing: AppSpace.s8,
        runSpacing: AppSpace.s8,
        children: [
          for (final division in [null, ...ClubDivision.values])
            AppChip(
              label: division?.label ?? '전체',
              selected: _division == division,
              onTap: () => setState(() => _division = division),
            ),
        ],
      ),
      if (shown.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s32),
          child: Text(
            '맞는 동아리를 찾지 못했어요. 다른 낱말로 찾거나 분과를 바꿔 보세요.',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium,
          ),
        ),
      if (shown.isNotEmpty) ...[
        const SizedBox(height: AppSpace.s28),
        Semantics(header: true, child: Text('모든 동아리 ${shown.length}', style: textTheme.titleLarge)),
        // 모집하는 곳을 먼저 보인다
        for (final club in shown.where(isOpen)) ClubRow(club),
        for (final club in shown.where((club) => !isOpen(club))) ClubRow(club),
      ],
    ];
  }
}
