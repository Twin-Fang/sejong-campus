import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../domain/entities/club.dart';
import '../club_labels.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_logo.dart';
import '../widgets/club_save_button.dart';

enum _KindTab {
  all('전체', ClubKind.values),
  central('중앙', [ClubKind.central]),
  certified('정인준·가인준', [ClubKind.certified, ClubKind.provisional]),
  small('소모임', [ClubKind.smallGroup]);

  const _KindTab(this.label, this.kinds);

  final String label;
  final List<ClubKind> kinds;
}

class ClubListPage extends StatelessWidget {
  const ClubListPage({super.key});

  @override
  Widget build(BuildContext context) => const BackScaffold(title: '동아리', body: ClubList());
}

/// 동아리 목록. 커뮤니티 탭과 동아리 화면이 함께 쓴다.
class ClubList extends ConsumerStatefulWidget {
  const ClubList({super.key});

  @override
  ConsumerState<ClubList> createState() => _ClubListState();
}

class _ClubListState extends ConsumerState<ClubList> {
  ClubDivision? _division;
  _KindTab _kind = _KindTab.all;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    return switch (ref.watch(clubListProvider)) {
      AsyncValue(value: final clubs?) => _content(clubs),
      AsyncValue(isLoading: true) => const SkeletonList(
        header: [SkeletonFilter()],
        row: SkeletonRow(leading: 48, isRound: true, lines: [.4, .7]),
      ),
      AsyncValue(:final error?) => MessageView.error(error, onRetry: () => ref.invalidate(clubListProvider)),
      _ => const SizedBox.shrink(),
    };
  }

  bool _matches(ClubSummary club) =>
      (_division == null || club.division == _division) &&
      _kind.kinds.contains(club.kind) &&
      '${club.name} ${club.activity} ${club.summary ?? ''}'.toLowerCase().contains(_query);

  Widget _content(List<ClubSummary> clubs) {
    final textTheme = Theme.of(context).textTheme;
    final shown = clubs.where(_matches).toList();
    final open = shown.where((club) => club.recruit?.status == RecruitStatus.open).toList();
    final sections = {
      '지금 모집해요': open.where((club) => club.recruit!.endsOn != null).toList()
        ..sort((a, b) => a.recruit!.endsOn!.compareTo(b.recruit!.endsOn!)),
      '언제든 지원할 수 있어요': open.where((club) => club.recruit!.endsOn == null).toList(),
      '곧 모집을 시작해요': shown.where((club) => club.recruit?.status == RecruitStatus.upcoming).toList()
        ..sort((a, b) => a.recruit!.startsOn.compareTo(b.recruit!.startsOn)),
      open.isEmpty ? '모든 동아리' : '다른 동아리': shown.where((club) => club.recruit == null).toList(),
    };
    return RefreshIndicator(
      // 실패하면 보던 목록을 그대로 둔다
      onRefresh: () => ref.refresh(clubListProvider.future).then((_) {}, onError: (_) {}),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.all(AppSpace.s20).add(EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom)),
        children: [
          AppTextField(
            hint: '동아리 이름이나 하는 일',
            textInputAction: TextInputAction.search,
            onChanged: (text) => setState(() => _query = text.trim().toLowerCase()),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: AppLinkButton(label: '내 동아리', arrow: true, onPressed: () => context.push('/clubs/mine')),
          ),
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
          for (final MapEntry(key: title, value: list) in sections.entries)
            if (list.isNotEmpty) ...[
              const SizedBox(height: AppSpace.s28),
              Semantics(header: true, child: Text('$title ${list.length}', style: textTheme.titleLarge)),
              for (final club in list) _ClubRow(club),
            ],
        ],
      ),
    );
  }
}

class _ClubRow extends StatelessWidget {
  const _ClubRow(this.club);

  final ClubSummary club;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final recruit = club.recruit;
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: () => context.push('/clubs/${club.id}'),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
              child: Row(
                spacing: AppSpace.s14,
                children: [
                  ClubLogo(name: club.name, logo: club.logo),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(club.name, style: textTheme.titleLarge),
                        Text([club.activity, ?club.room].join(' · '), style: textTheme.bodyMedium),
                        if (recruit != null && (recruit.endsOn != null || recruit.status == RecruitStatus.upcoming))
                          Text(
                            recruitLabel(recruit),
                            style: textTheme.bodyMedium?.copyWith(
                              fontWeight: AppFont.bold,
                              color: isClosingSoon(recruit) ? context.colors.fgBrand : context.colors.fgNeutral,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        ClubSaveButton(clubId: club.id),
      ],
    );
  }
}
