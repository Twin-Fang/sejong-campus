import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../community/presentation/widgets/home_part.dart';
import '../../domain/entities/event.dart';
import '../../event_providers.dart';
import 'event_rows.dart';

const _maxEvents = 3;

/// 커뮤니티 첫 화면의 행사. 당첨된 행사와 신청할 수 있는 행사를 보인다.
class CommunityEvents extends ConsumerWidget {
  const CommunityEvents({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(eventsProvider);
    List<EventSummary> shown(Events events) => [
      ...events.mine.where((event) => event.entry?.state == EntryState.won && !event.canceled),
      ...events.available,
    ].take(_maxEvents).toList();
    final isEmpty = async.value != null && shown(async.value!).isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomePartTitle(
          title: '행사',
          description: isEmpty ? '새 행사가 올라오면 여기에 보여요' : null,
          onTap: () => context.push('/events'),
        ),
        HomePart(
          value: async,
          onRetry: () => ref.invalidate(eventsProvider),
          errorText: '행사를 불러오지 못했어요',
          builder: (events) => EventRows(shown(events), now: events.serverTime),
        ),
      ],
    );
  }
}
