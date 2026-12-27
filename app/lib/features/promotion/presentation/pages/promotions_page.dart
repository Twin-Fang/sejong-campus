import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../banner/banner_providers.dart';
import '../../../banner/domain/entities/app_banner.dart';
import '../../../banner/presentation/widgets/banner_slot.dart';
import '../../../event/presentation/providers/server_clock.dart';
import '../../../event/presentation/widgets/event_rows.dart' show EventNote;
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/promotion.dart';
import '../../promotion_providers.dart';
import '../promotion_labels.dart';
import '../widgets/promotion_art.dart';

const _tabs = [(PromotionStage.now, '진행 중'), (PromotionStage.soon, '곧 열려요'), (PromotionStage.ended, '끝났어요')];

/// 세종캠퍼스가 여는 이벤트. 시각이 지나면 다시 받지 않아도 묶음이 옮겨 간다.
class PromotionsPage extends ConsumerStatefulWidget {
  const PromotionsPage({super.key});

  @override
  ConsumerState<PromotionsPage> createState() => _PromotionsPageState();
}

class _PromotionsPageState extends ConsumerState<PromotionsPage> {
  PromotionStage _tab = PromotionStage.now;
  ServerClock? _clock;
  DateTime? _now;
  late final _ticker = ServerTicker(
    onTick: (now) => setState(() => _now = now),
    onDrift: () => ref.invalidate(promotionsProvider),
  );

  @override
  void initState() {
    super.initState();
    ref.listenManual(promotionsProvider, (_, next) {
      if (next.isLoading || !next.hasValue) return;
      _clock = ServerClock(next.requireValue.serverTime);
      _run();
    }, fireImmediately: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 위에 다른 화면이 덮인 동안에는 시계를 멈춘다. 그리는 도중에는 상태를 바꿀 수 없다
    TickerMode.valuesOf(context).enabled ? WidgetsBinding.instance.addPostFrameCallback((_) => _run()) : _ticker.stop();
  }

  void _run() {
    final clock = _clock;
    if (mounted && clock != null && TickerMode.valuesOf(context).enabled) _ticker.start(clock);
  }

  @override
  void dispose() {
    _ticker.stop();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref
      ..invalidate(promotionsProvider)
      ..invalidate(bannersProvider(BannerPlace.promotions));
    // 실패는 화면이 알린다
    await ref.read(promotionsProvider.future).then<void>((_) {}, onError: (_) {});
  }

  /// 이벤트를 연다. 그 화면에서 다른 이벤트를 보겠다고 하면 "진행 중"으로 돌아온다.
  Future<void> _open(PromotionSummary promotion) async {
    final wantsOthers = await context.push<bool>('/promotions/${promotion.id}') ?? false;
    if (wantsOthers && mounted) setState(() => _tab = PromotionStage.now);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(promotionsProvider), promotions = currentOf(async);
    return RefetchOnReturn(
      path: '/promotions',
      onReturn: () => ref.invalidate(promotionsProvider),
      child: BackScaffold(
        title: '이벤트',
        subtitle: '세종캠퍼스가 열어요',
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppLineTabs(options: _tabs, selected: _tab, onSelect: (tab) => setState(() => _tab = tab)),
            Expanded(
              child: promotions == null
                  ? async.hasError && !async.isLoading
                        ? MessageView.error(async.error!, title: '이벤트를 불러오지 못했어요', onRetry: _refresh)
                        : const SkeletonList(row: SkeletonRow(leading: 76, lines: [.4, .7, .5]))
                  : AppRefreshView(
                      key: ValueKey(_tab),
                      onRefresh: _refresh,
                      slivers: [SliverToBoxAdapter(child: _content(promotions))],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(Promotions promotions) {
    final now = _now ?? promotions.serverTime;
    final rows = promotions.rows.where((it) => it.stageAt(now) == _tab).toList();
    // 끝난 것은 최근 것부터, 나머지는 먼저 끝나거나 열리는 것부터
    final shown = switch (_tab) {
      PromotionStage.now => rows,
      PromotionStage.soon => rows..sort((a, b) => a.startsAt.compareTo(b.startsAt)),
      PromotionStage.ended => rows.reversed.toList(),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_tab == PromotionStage.now)
          const BannerSlot(
            BannerPlace.promotions,
            padding: EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s16, AppSpace.s20, AppSpace.s4),
          ),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s20),
            child: EventNote(switch (_tab) {
              PromotionStage.now => '새 이벤트가 열리면 여기에 보여요.',
              PromotionStage.soon => '열릴 이벤트가 정해지면 여기에 보여요.',
              PromotionStage.ended => '끝난 이벤트의 결과를 여기에서 볼 수 있어요.',
            }),
          ),
        for (final (index, promotion) in shown.indexed) ...[
          if (index > 0) const Divider(indent: AppSpace.s20, endIndent: AppSpace.s20),
          _PromotionRow(promotion, now: now, onTap: () => _open(promotion)),
        ],
        if (_tab == PromotionStage.now) ...[
          const SizedBox(height: AppSpace.s16),
          const SectionGap(),
          const SizedBox(height: AppSpace.s8),
          AppRow(
            icon: 'assets/icons/todos.svg',
            label: '매일 하는 미션',
            description: '연속 출석과 오늘의 미션은 크레딧에 있어요',
            onTap: () => context.push('/credit'),
          ),
          AppRow(
            icon: 'assets/icons/events.svg',
            label: '학생회와 동아리의 행사',
            description: '간식 나눔이나 모임은 행사에 있어요',
            onTap: () => context.push('/events'),
          ),
        ],
        const SizedBox(height: AppSpace.s20),
      ],
    );
  }
}

class _PromotionRow extends StatelessWidget {
  const _PromotionRow(this.promotion, {required this.now, required this.onTap});

  final PromotionSummary promotion;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final when = whenOf(promotion, now), mine = mineText(promotion);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s16),
            child: Row(
              spacing: AppSpace.s16,
              children: [
                PromotionArt(promotion, small: true),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        keepWords(when.text),
                        style: textTheme.bodyMedium?.copyWith(
                          color: when.isHot ? colors.fgBrand : null,
                          fontWeight: AppFont.bold,
                        ),
                      ),
                      Text(keepWords(promotion.title), style: textTheme.titleLarge),
                      Text(keepWords(aboutText(promotion)), style: textTheme.bodyMedium),
                      if (mine != null)
                        Text(
                          keepWords(mine),
                          style: textTheme.bodyMedium?.copyWith(color: colors.fgBrand, fontWeight: AppFont.bold),
                        ),
                    ],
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
