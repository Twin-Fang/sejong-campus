import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/notification_item.dart';

class NotificationTile extends StatelessWidget {
  const NotificationTile({super.key, required this.item, required this.onTap});

  final NotificationItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 16, 20, 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 읽지 않은 알림은 점으로 알린다. 읽어도 글이 움직이지 않게 자리는 남긴다
              SizedBox(
                width: 16,
                height: 24,
                child: item.read
                    ? null
                    : Center(
                        child: Semantics(
                          label: '읽지 않음',
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(color: colors.fgBrand, shape: BoxShape.circle),
                          ),
                        ),
                      ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(item.title, style: textTheme.bodyLarge?.copyWith(color: item.read ? colors.fgMuted : null)),
                    Text(item.body, maxLines: 3, overflow: TextOverflow.ellipsis, style: textTheme.bodyMedium),
                    Text(receivedText(item.createdAt), style: textTheme.labelSmall?.copyWith(color: colors.fgSubtle)),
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

/// 받은 때를 한국 시각으로. 예: 12월 24일 18:00
String receivedText(DateTime time) {
  final at = time.toUtc().add(const Duration(hours: 9));
  String two(int n) => '$n'.padLeft(2, '0');
  return '${at.month}월 ${at.day}일 ${two(at.hour)}:${two(at.minute)}';
}
