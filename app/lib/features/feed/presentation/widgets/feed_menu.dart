import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/choice_sheet.dart';
import '../../../community/presentation/widgets/content_menu.dart';
import '../../domain/repositories/feed_repository.dart';
import '../../feed_providers.dart';
import '../providers/feed_data_providers.dart';

enum _Action {
  edit('고치기'),
  delete('지우기'),
  report('신고하기'),
  block('이 학생 차단하기');

  const _Action(this.label);

  final String label;
}

/// 글, 댓글, 스토리의 점 세 개. 내 것이면 고치기([onEdit]가 있을 때)와 지우기, 남의 것이면 신고와 차단이 나온다.
/// [onGone]은 지우거나 차단해서 더 볼 수 없을 때 부른다.
Future<void> openFeedMenu(
  BuildContext context,
  WidgetRef ref, {
  required FeedTarget target,
  required bool mine,
  required String authorId,
  required VoidCallback onGone,
  VoidCallback? onEdit,
}) async {
  final repository = ref.read(feedRepositoryProvider);
  final action = await showChoiceSheet(
    context,
    title: '무엇을 할까요?',
    choices: [
      for (final action
          in mine ? [if (onEdit != null) _Action.edit, _Action.delete] : const [_Action.report, _Action.block])
        (value: action, label: action.label, detail: null),
    ],
  );
  if (action == null || !context.mounted) return;
  switch (action) {
    case _Action.edit:
      onEdit!();
    case _Action.delete:
      final (title, message, done) = switch (target.kind) {
        FeedTargetKind.post => ('이 사진을 지울까요?', '좋아요와 댓글도 함께 지워요. 되돌릴 수 없어요.', '사진을 지웠어요'),
        FeedTargetKind.comment => ('이 댓글을 지울까요?', '되돌릴 수 없어요.', '댓글을 지웠어요'),
        FeedTargetKind.story => ('이 스토리를 지울까요?', '되돌릴 수 없어요.', '스토리를 지웠어요'),
      };
      if (!await showConfirmDialog(context, title: title, message: message, confirmLabel: '지우기') || !context.mounted) {
        return;
      }
      if (!await attempt(context, () => repository.delete(target)) || !context.mounted) return;
      showNotice(context, done);
      onGone();
    case _Action.report:
      await askReport(context, (reason) => repository.report(target, reason));
    case _Action.block:
      await blockStudent(context, ref, authorId, () => repository.blockAuthor(target), onGone);
  }
}

/// 묻고 나서 차단한다. 그 학생의 사진, 댓글, 스토리가 화면에서 바로 사라진다.
Future<void> blockStudent(
  BuildContext context,
  WidgetRef ref,
  String memberId,
  Future<void> Function() block,
  VoidCallback onGone,
) async {
  final confirmed = await showConfirmDialog(
    context,
    title: '이 학생을 차단할까요?',
    message: '서로의 사진과 스토리가 보이지 않아요. 내 정보에서 언제든 풀 수 있어요.',
    confirmLabel: '차단하기',
  );
  if (!confirmed || !context.mounted) return;
  if (!await attempt(context, block) || !context.mounted) return;
  ref.read(feedPostsProvider.notifier).removeWhere((post) => post.author.id == memberId);
  ref
    ..invalidate(storiesProvider)
    ..invalidate(feedCommentsProvider);
  showNotice(context, '차단했어요');
  onGone();
}
