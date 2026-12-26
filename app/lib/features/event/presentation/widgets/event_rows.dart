import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../community/presentation/widgets/load_more_button.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/event.dart';
import '../../event_providers.dart';
import '../event_labels.dart';

const _nextPath = 'M9 6l6 6-6 6';
const _side = EdgeInsets.symmetric(horizontal: AppSpace.s20);

/// 행사 목록. [hosted]면 운영진이 보는 말로 적고 신청 현황으로 간다.
class EventRows extends StatelessWidget {
  const EventRows(this.events, {super.key, required this.now, this.hosted = false});

  final List<EventSummary> events;
  final DateTime now;
  final bool hosted;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final (index, event) in events.indexed) ...[
        if (index > 0) const Divider(indent: AppSpace.s20, endIndent: AppSpace.s20),
        _EventRow(event, now: now, hosted: hosted),
      ],
    ],
  );
}

class _EventRow extends StatelessWidget {
  const _EventRow(this.event, {required this.now, required this.hosted});

  final EventSummary event;
  final DateTime now;
  final bool hosted;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final (:state, :about, :isHot) = hosted
        ? (state: stageText(event, now), about: hostText(event), isHot: false)
        : eventRowText(event, now);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          // 당첨된 행사는 바탕색으로 짚는다
          color: isHot && event.entry != null ? colors.bgBrandWeak : Colors.transparent,
          child: InkWell(
            onTap: () => context.push('/events/${event.id}${hosted ? '/manage' : ''}'),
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
                            color: isHot ? colors.fgBrand : colors.fgNeutral,
                            fontWeight: AppFont.bold,
                          ),
                        ),
                        Text(keepWords(event.name), style: textTheme.titleLarge),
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
      ),
    );
  }
}

/// 한 쪽씩 더 받는 행사 목록. 기기 시각은 며칠 지난 행사인지 볼 때만 쓴다.
class PagedEvents extends ConsumerWidget {
  const PagedEvents(this.list, {super.key, required this.empty});

  final EventList list;

  /// 비었을 때 보이는 글.
  final String empty;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = eventListProvider(list), async = ref.watch(provider);
    final events = currentOf(async);
    if (events == null) {
      return Padding(
        padding: _side,
        child: async.hasError && !async.isLoading
            ? SectionFailed(errorMessageOf(async.error!), onRetry: () => ref.invalidate(provider))
            : const SkeletonRow(lines: [.4, .6, .5]),
      );
    }
    if (events.rows.isEmpty) return EventNote(empty);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        EventRows(events.rows, now: DateTime.now(), hosted: list == EventList.hosted),
        if (events.hasMore) LoadMoreButton(label: '더 보기', onLoad: ref.read(provider.notifier).loadMore),
      ],
    );
  }
}

/// 비었을 때 목록 자리에 보이는 글.
class EventNote extends StatelessWidget {
  const EventNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s8),
    child: Text(keepWords(text), style: Theme.of(context).textTheme.bodyMedium),
  );
}

/// 목록의 제목.
class EventHeading extends StatelessWidget {
  const EventHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s24, AppSpace.s20, AppSpace.s4),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: AppFont.s21)),
    ),
  );
}
