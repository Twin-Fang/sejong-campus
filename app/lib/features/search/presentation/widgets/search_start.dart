import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/drop_motion.dart';
import '../../../../core/widgets/swipe_back_page.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/search_drop.dart';
import '../../../intro/presentation/widgets/previews.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../providers/search_thread_provider.dart';

const _examples = ['오늘 마감하는 공지', '내가 받을 수 있는 장학금', '시간표는 어디에서 짜?', '안 쓰는 책을 팔고 싶어'];
const _clockPath = 'M12 4a8 8 0 1 0 0 16a8 8 0 1 0 0-16M12 7.5V12l3 2';

/// 검색을 열었을 때의 첫 모습: 아직 묻지 않은 물어볼 만한 것과 지난 질문. 로그인 전에는 지난 질문 자리에 예시를 보인다.
class SearchStart extends ConsumerWidget {
  const SearchStart({
    super.key,
    required this.turns,
    required this.busy,
    required this.history,
    required this.onAsk,
    required this.onPick,
  });

  final List<SearchTurn> turns;
  final bool busy;

  /// 지난 질문을 받는 중이거나 받지 못했을 때의 안내.
  final Widget? history;
  final ValueChanged<String> onAsk;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final guest = ref.watch(sessionTokenProvider) == null;
    final examples = _examples.where((example) => !turns.any((turn) => turn.question == example));
    return TouchRipples(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s16),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          Rise(order: 1, child: Text('무엇이 궁금하세요?', style: textTheme.headlineMedium)),
          const SizedBox(height: AppSpace.s16),
          Rise(
            order: 2,
            child: Wrap(
              spacing: AppSpace.s8,
              runSpacing: AppSpace.s8,
              children: [
                for (final example in examples)
                  AppChip(label: example, selected: false, onTap: busy ? null : () => onAsk(example)),
              ],
            ),
          ),
          const SizedBox(height: AppSpace.s32),
          if (guest)
            Rise(
              order: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.s20,
                children: [
                  Text(keepWords('궁금한 걸 물어보면 근거가 된 공지와 함께 답해 드려요.'), style: textTheme.bodyMedium),
                  Semantics(label: '예시 화면', container: true, child: const AskPreview()),
                  Text('예시로 만든 화면이에요', textAlign: TextAlign.center, style: textTheme.bodyMedium),
                ],
              ),
            )
          else ...[
            Rise(order: 3, child: Text('지난 질문', style: textTheme.titleLarge)),
            const SizedBox(height: AppSpace.s8),
            ?history,
            if (turns.isEmpty && history == null) Text('물어본 질문과 답이 여기에 모여요.', style: textTheme.bodyMedium),
            for (final (index, turn) in turns.reversed.indexed)
              Rise(
                order: 4 + index,
                child: _PastRow(turn: turn, onTap: () => onPick(turn.id)),
              ),
          ],
        ],
      ),
    );
  }
}

class _PastRow extends StatelessWidget {
  const _PastRow({required this.turn, required this.onTap});

  final SearchTurn turn;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: context.colors.strokeWeak)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
          child: Row(
            spacing: AppSpace.s12,
            children: [
              LineIcon(_clockPath, size: 20, color: context.colors.fgSubtle),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      keepWords(turn.question),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyLarge,
                    ),
                    Text(_when(turn), style: textTheme.bodyMedium),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _when(SearchTurn turn) {
  if (turn.isLoading) return '답을 찾고 있어요';
  if (turn.error != null) return '답을 받지 못했어요';
  final askedAt = turn.askedAt;
  if (askedAt == null) return '오늘';
  // 서울 날짜로 센다
  final at = askedAt.toUtc().add(const Duration(hours: 9)), now = seoulNow();
  final days = DateTime.utc(now.year, now.month, now.day).difference(DateTime.utc(at.year, at.month, at.day)).inDays;
  return switch (days) {
    0 => '오늘',
    1 => '어제',
    _ => '${at.month}월 ${at.day}일',
  };
}

/// 검색 화면이 열릴 때 위에서부터 차례로([order]) 올라오며 진해진다.
class Rise extends StatelessWidget {
  const Rise({super.key, required this.order, required this.child});

  final int order;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final appear = DropMotion.part(
      ownMotionOf(context),
      // 화면 아래의 줄까지 기다리게 하지 않는다
      DropMotion.content + DropMotion.contentStep * order.clamp(0, 10),
      DropMotion.contentLength,
      Curves.easeOutCubic,
    );
    return FadeTransition(
      opacity: appear,
      child: AnimatedBuilder(
        animation: appear,
        builder: (_, child) =>
            Transform.translate(offset: Offset(0, AppMotion.rise * (1 - appear.value)), child: child),
        child: child,
      ),
    );
  }
}
