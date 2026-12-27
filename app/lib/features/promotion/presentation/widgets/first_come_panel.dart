import 'package:flutter/material.dart';

import '../../../event/presentation/event_labels.dart';
import '../../../event/presentation/widgets/event_state_panel.dart';
import '../../domain/entities/promotion.dart';

/// 여는 때까지의 시계와 지금 받을 수 있는지. 행사 신청과 같은 모양이다. 남은 개수는 보이지 않는다.
class FirstComePanel extends StatelessWidget {
  const FirstComePanel(this.promotion, {super.key, required this.now, required this.isPressing});

  final Promotion promotion;
  final DateTime now;
  final bool isPressing;

  @override
  Widget build(BuildContext context) {
    final PromotionSummary(:startsAt, :isStopped, :isSoldOut, :prizes) = promotion.summary;
    final total = prizes.fold(0, (sum, it) => sum + it.quantity);
    switch (promotion.summary.stageAt(now)) {
      case PromotionStage.soon:
        return StatePanel(
          small: '${shortAt(startsAt, now)}에 열려요',
          big: BigCount(leftText(startsAt.difference(now))),
          note: '시각은 서버에 맞췄어요. 로그인은 확인했으니 그대로 기다리면 돼요.',
        );
      case PromotionStage.now:
        return Semantics(
          liveRegion: true,
          child: StatePanel(
            small: '지금 받을 수 있어요',
            big: BigCount(peopleText(total)),
            note: isPressing ? '순서를 확인하고 있어요.' : '먼저 누른 순서로 정해요.',
          ),
        );
      case PromotionStage.ended:
        final at = promotion.result?.decidedAt;
        return Semantics(
          liveRegion: true,
          child: StatePanel(
            small: isSoldOut && total > 0
                ? '${peopleText(total)}이 ${at == null ? '' : '${secondsText(at)}에 '}모두 받았어요'
                : null,
            big: Text(
              isStopped
                  ? '지금은 멈춘 이벤트예요'
                  : isSoldOut
                  ? '모두 나갔어요'
                  : '끝난 이벤트예요',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            note: isSoldOut ? '준비한 경품이 더 남지 않았어요. 다른 이벤트를 찾아보세요.' : '다른 이벤트를 찾아보세요.',
          ),
        );
    }
  }
}
