import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../domain/entities/market_item.dart';
import 'market_photo.dart';

const _nextPath = 'M9 6l6 6-6 6';

/// 여러 종류가 섞인 목록의 글 하나와 지금 상태. [actionLabel]이 있으면 화살표 대신 바로 누를 버튼이 붙는다.
class TradeRow extends StatelessWidget {
  const TradeRow({
    super.key,
    required this.item,
    required this.status,
    this.urgent = false,
    this.done = false,
    this.actionLabel,
    this.onAction,
  });

  final MarketItem item;
  final String status;

  /// 내가 할 일이 있거나 오늘 만난다.
  final bool urgent;
  final bool done;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final action = actionLabel == null
        ? null
        : AppButton(label: actionLabel!, neutral: true, compact: true, onPressed: onAction);
    // 큰 글자에서는 버튼이 글을 밀어내지 않게 아래에 둔다
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return InkWell(
      onTap: () => context.push('/market/${item.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s16),
        child: Row(
          spacing: AppSpace.s14,
          children: [
            MarketPhoto(item, size: 56, faded: done),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.type.label, style: textTheme.bodyMedium),
                  Text(
                    keepWords(item.title),
                    style: textTheme.bodyLarge?.copyWith(
                      fontWeight: AppFont.bold,
                      color: done ? colors.fgSubtle : null,
                    ),
                  ),
                  Text(
                    keepWords(status),
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: AppFont.bold,
                      color: done ? colors.fgSubtle : (urgent ? colors.fgBrand : colors.fgNeutral),
                    ),
                  ),
                  if (large) ?action,
                ],
              ),
            ),
            if (action == null) LineIcon(_nextPath, size: 20, color: colors.fgSubtle) else if (!large) action,
          ],
        ),
      ),
    );
  }
}
