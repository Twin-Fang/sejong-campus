import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/meet.dart';
import '../../meet_providers.dart';
import '../meet_labels.dart';

const _nextPath = 'M9 6l6 6-6 6';

/// 약속 목록. 만든 방과 참여한 방을 탭으로 나눈다.
class MeetsPage extends ConsumerStatefulWidget {
  const MeetsPage({super.key});

  @override
  ConsumerState<MeetsPage> createState() => _MeetsPageState();
}

class _MeetsPageState extends ConsumerState<MeetsPage> {
  /// 고른 탭. 고르기 전에는 만든 방이 있으면 만든 방이다.
  bool? _mine;

  Future<void> _refresh() async {
    ref.invalidate(meetsProvider);
    try {
      await ref.read(meetsProvider.future);
    } catch (_) {
      // 까닭은 화면이 보여 준다
    }
  }

  void _create() => context.push('/meets/new');

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(meetsProvider);
    final meets = currentOf(async);
    return RefetchOnReturn(
      path: '/meets',
      onReturn: () => ref.invalidate(meetsProvider),
      child: BackScaffold(
        title: '약속',
        body: meets != null
            ? meets.created.isEmpty && meets.joined.isEmpty
                  ? EmptyView(
                      icon: clockPath,
                      title: '언제 만날지 여기에서 정해요',
                      message: '되는 시간을 각자 칠하면 모두 만날 수 있는 때를 찾아 드려요.',
                      actionLabel: '약속 만들기',
                      onAction: _create,
                    )
                  : _list(meets)
            : async.hasError && !async.isLoading
            ? MessageView.error(async.error!, title: '약속을 불러오지 못했어요', onRetry: _refresh)
            : const SkeletonList(row: SkeletonRow(lines: [.4, .6, .5])),
      ),
    );
  }

  Widget _list(Meets meets) {
    final mine = _mine ?? meets.created.isNotEmpty;
    final shown = mine ? meets.created : meets.joined;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppLineTabs(
          options: [(true, '만든 방 ${meets.created.length}'), (false, '참여한 방 ${meets.joined.length}')],
          selected: mine,
          onSelect: (value) => setState(() => _mine = value),
        ),
        Expanded(
          child: AppRefreshView(
            key: ValueKey(mine),
            onRefresh: _refresh,
            slivers: [
              if (shown.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.all(AppSpace.s20),
                  sliver: SliverToBoxAdapter(
                    child: Text(
                      keepWords(mine ? '약속을 만들면 여기에 보여요.' : '초대받은 약속이 여기에 보여요.'),
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                )
              else
                SliverList.separated(
                  itemCount: shown.length,
                  separatorBuilder: (_, _) => const Divider(indent: AppSpace.s20, endIndent: AppSpace.s20),
                  itemBuilder: (_, index) => _MeetRow(shown[index], mine: mine),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, AppSpace.s12),
          child: AppButton(label: '약속 만들기', onPressed: _create),
        ),
      ],
    );
  }
}

class _MeetRow extends StatelessWidget {
  const _MeetRow(this.meet, {required this.mine});

  final MeetSummary meet;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final (:state, :about, :isTodo) = meetRowText(meet, mine: mine);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => context.push('/meets/${meet.id}'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s14),
            child: Row(
              spacing: AppSpace.s12,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        keepWords(state),
                        style: textTheme.bodyMedium?.copyWith(
                          color: isTodo ? colors.fgBrand : colors.fgNeutral,
                          fontWeight: AppFont.bold,
                        ),
                      ),
                      Text(meet.name, style: textTheme.titleLarge),
                      Text(keepWords(about), style: textTheme.bodyMedium),
                    ],
                  ),
                ),
                LineIcon(_nextPath, size: 20, color: colors.fgSubtle),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
