import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/app_button.dart';
import '../providers/knowledge_provider.dart';

/// 받지 못한 공지의 상세를 다시 받는다.
void retryFailed(WidgetRef ref, KnowledgeBoard board) {
  for (final id in board.errors.keys) {
    ref.invalidate(knowledgeDetailProvider(id));
  }
}

/// 상세를 받지 못해 묶지 못한 공지가 몇 건인지 알리고 다시 받게 한다.
class FailedNotices extends ConsumerWidget {
  const FailedNotices(this.board, {super.key});

  final KnowledgeBoard board;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('공지 ${board.errors.length}건을 불러오지 못했어요', style: Theme.of(context).textTheme.bodyLarge),
        AppLinkButton(
          label: board.retrying ? '찾고 있어요' : '다시 시도하기',
          onPressed: board.retrying ? null : () => retryFailed(ref, board),
        ),
      ],
    );
  }
}
