import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/notice.dart';

class NoticeTile extends StatelessWidget {
  const NoticeTile({super.key, required this.notice});

  final Notice notice;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final applyEnd = notice.applyEnd;
    return InkWell(
      onTap: () => context.push('/notices/${notice.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Text(notice.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: textTheme.bodyLarge),
            Text(notice.organization, style: textTheme.bodyMedium),
            if (applyEnd != null)
              Text(
                '${applyEnd.month}월 ${applyEnd.day}일까지 신청할 수 있어요',
                style: textTheme.bodyMedium?.copyWith(color: context.colors.fgBrand),
              ),
          ],
        ),
      ),
    );
  }
}
