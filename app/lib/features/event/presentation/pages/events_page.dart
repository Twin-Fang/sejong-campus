import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/event.dart';
import '../../event_providers.dart';
import '../widgets/event_rows.dart';

/// 행사 목록. 내가 신청한 것이 먼저 나온다. 행사를 맡은 학생에게는 올리기와 맡은 행사도 보인다.
class EventsPage extends ConsumerWidget {
  const EventsPage({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref
      ..invalidate(eventsProvider)
      ..invalidate(eventListProvider(EventList.hosted));
    try {
      await ref.read(eventsProvider.future);
    } catch (_) {
      // 까닭은 화면이 보여 준다
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(eventsProvider), events = currentOf(async);
    final isHost = currentOf(ref.watch(eventOptionsProvider))?.hosts.isNotEmpty ?? false;
    return RefetchOnReturn(
      path: '/events',
      onReturn: () => ref
        ..invalidate(eventsProvider)
        ..invalidate(eventListProvider(EventList.hosted)),
      child: BackScaffold(
        title: '행사',
        body: events == null
            ? async.hasError && !async.isLoading
                  ? MessageView.error(async.error!, title: '행사를 불러오지 못했어요', onRetry: () => _refresh(ref))
                  : const SkeletonList(row: SkeletonRow(lines: [.4, .6, .5]))
            : Column(
                children: [
                  Expanded(
                    child: AppRefreshView(
                      onRefresh: () => _refresh(ref),
                      slivers: [SliverToBoxAdapter(child: _content(context, events, isHost: isHost))],
                    ),
                  ),
                  if (isHost)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, AppSpace.s12),
                      child: AppButton(label: '행사 올리기', onPressed: () => context.push('/events/new')),
                    ),
                ],
              ),
      ),
    );
  }

  Widget _content(BuildContext context, Events events, {required bool isHost}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (events.mine.isNotEmpty) ...[const EventHeading('내가 신청한 행사'), EventRows(events.mine, now: events.serverTime)],
      const EventHeading('신청할 수 있는 행사'),
      if (events.available.isEmpty)
        const EventNote('새 행사가 올라오면 여기에 보여요.')
      else
        EventRows(events.available, now: events.serverTime),
      if (isHost) ...const [
        EventHeading('맡은 행사'),
        PagedEvents(EventList.hosted, empty: '행사를 올리면 여기에서 신청 현황을 볼 수 있어요.'),
      ],
      const SizedBox(height: AppSpace.s20),
      const SectionGap(),
      AppRow(label: '지난 행사', onTap: () => context.push('/events/past')),
      const SizedBox(height: AppSpace.s20),
    ],
  );
}

/// 끝난 행사.
class PastEventsPage extends StatelessWidget {
  const PastEventsPage({super.key});

  @override
  Widget build(BuildContext context) => const BackScaffold(
    title: '지난 행사',
    body: SingleChildScrollView(
      padding: EdgeInsets.symmetric(vertical: AppSpace.s8),
      child: PagedEvents(EventList.past, empty: '행사가 끝나면 여기에 모여요.'),
    ),
  );
}
