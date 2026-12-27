import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../community/presentation/community_labels.dart';
import '../../domain/entities/market_item.dart';
import '../market_look.dart';
import '../providers/market_data_providers.dart';

const _peoplePath =
    'M9 5a3 3 0 1 0 0 6a3 3 0 1 0 0-6M3.5 19a5.5 5.5 0 0 1 11 0M15.5 5.4a3 3 0 0 1 0 5.2M17 14.2a5.5 5.5 0 0 1 3.5 4.8';
const _chatPath = 'M5 5h14a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1h-8l-5 3v-3H5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1Z';

/// 대화한 채팅방과 관심의 수. 0인 것은 숨기고, 모인 사람([people])이 있으면 앞에 적는다.
class ItemCounts extends ConsumerWidget {
  const ItemCounts(this.item, {super.key, this.people});

  final MarketItem item;
  final String? people;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final likes = ref.watchLikes(item).count;
    return Wrap(
      alignment: WrapAlignment.end,
      spacing: AppSpace.s6,
      children: [
        if (people case final people?) _count(context, _peoplePath, 16, people, people, isFilled: false),
        if (item.chatCount > 0) _count(context, _chatPath, 17, '${item.chatCount}', '채팅 ${item.chatCount}개'),
        if (likes > 0) _count(context, heartPath, 18, '$likes', '관심 $likes개'),
      ],
    );
  }

  Widget _count(BuildContext context, String icon, double size, String text, String label, {bool isFilled = true}) =>
      Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpace.s2,
        children: [
          LineIcon(icon, size: size, color: context.colors.fgPlaceholder, filled: isFilled),
          Flexible(
            child: Text(text, semanticsLabel: label, style: MarketText.count),
          ),
        ],
      );
}
