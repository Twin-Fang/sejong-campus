import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/state_label.dart';
import '../../../chat/domain/entities/chat.dart';
import '../../../chat/presentation/providers/chat_room_provider.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/market_item.dart';
import '../market_labels.dart';
import '../providers/market_data_providers.dart';
import 'market_photo.dart';
import 'people_count.dart';

/// 채팅방 위에 붙는 글 요약. 누르면 글로 간다. 지웠거나 볼 수 없는 글이면 요약 없이 대화만 보인다.
class ChatStrip extends ConsumerWidget {
  const ChatStrip({super.key, required this.room});

  final ChatRoom room;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 예약, 참여, 나가기는 방에 안내로 남는다. 안내가 올 때마다 글도 다시 받는다
    ref.listen(
      chatRoomProvider(room.id).select((state) => state.messages.where((it) => it.isNote).lastOrNull?.id),
      (_, _) => ref.invalidate(marketDetailProvider(room.targetId)),
    );
    final detail = ref.watch(marketDetailProvider(room.targetId)).value;
    if (detail == null) return const SizedBox.shrink();
    final item = detail.item;
    final textTheme = Theme.of(context).textTheme;
    final small = textTheme.labelSmall?.copyWith(color: context.colors.fgMuted);
    final price = textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold);
    final (about, title) = switch (item.type) {
      MarketType.groupBuy => ('1명에 ${item.priceText}', untilText(item.deadline!)),
      MarketType.meal => (item.place, whenText(item.deadline!)),
      _ => (null, item.title),
    };
    return MergeSemantics(
      child: InkWell(
        onTap: () => context.push('/market/${item.id}'),
        child: Container(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: context.colors.strokeWeak)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s10),
          child: Row(
            spacing: AppSpace.s12,
            children: [
              MarketPhoto(item, size: 44, url: detail.images.firstOrNull?.url),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      [item.type.label, ?about].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: small,
                    ),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyLarge?.copyWith(fontSize: AppFont.s15, fontWeight: AppFont.bold),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: AppSpace.s4,
                children: item.capacity == null
                    ? [
                        Text(item.priceText, style: price),
                        if (item.isSold || item.status == SaleStatus.reserved)
                          StateLabel(item.type == MarketType.errand ? '마쳤어요' : item.status.label),
                      ]
                    : [
                        Text(item.gatheredText, style: price),
                        SizedBox(
                          width: 76,
                          child: PeopleBar(count: item.participantCount, capacity: item.capacity!),
                        ),
                      ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
