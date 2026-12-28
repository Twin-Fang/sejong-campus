import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/content_menu.dart';
import '../../../official/presentation/providers/official_data_providers.dart';
import '../../../student_news/presentation/providers/student_news_data_providers.dart';
import '../../domain/entities/feed_member.dart';
import '../../domain/repositories/feed_repository.dart';
import '../../feed_providers.dart';
import '../feed_tone.dart';
import '../providers/feed_data_providers.dart';
import 'feed_sheet.dart';

enum _Action {
  edit('고치기', FeedGlyph.edit),
  delete('지우기', FeedGlyph.trash),
  block('이 학생 차단하기', FeedGlyph.block),
  report('신고하기', FeedGlyph.report);

  const _Action(this.label, this.icon);

  final String label;
  final String icon;

  bool get isWarning => this == delete || this == report;
}

/// 글, 댓글, 스토리의 점 세 개. 내 것이면 고치기([onEdit]가 있을 때)와 지우기, 남의 것이면 신고와 차단이 나온다.
/// [isRemovable]이면 남의 것도 지울 수 있다. 내 스토리의 질문에 온 답이다.
/// [onGone]은 지우거나 차단해서 더 볼 수 없을 때 부른다.
Future<void> openFeedMenu(
  BuildContext context,
  WidgetRef ref, {
  required FeedTarget target,
  required bool mine,
  required FeedMember author,
  required VoidCallback onGone,
  VoidCallback? onEdit,
  bool isRemovable = false,
}) async {
  final repository = ref.read(feedRepositoryProvider);
  final isOfficial = author.official != null;
  final action = await showFeedMenuSheet(context, [
    for (final action
        in mine
            ? [if (onEdit != null) _Action.edit, _Action.delete]
            : [if (isRemovable) _Action.delete, _Action.block, _Action.report])
      (
        value: action,
        label: isOfficial && action == _Action.block ? '이 계정 차단하기' : action.label,
        icon: action.icon,
        isWarning: action.isWarning,
      ),
  ]);
  if (action == null || !context.mounted) return;
  switch (action) {
    case _Action.edit:
      onEdit!();
    case _Action.delete:
      final (title, message, done) = switch (target.kind) {
        FeedTargetKind.post => ('이 사진을 지울까요?', '좋아요와 댓글도 함께 지워요. 되돌릴 수 없어요.', '사진을 지웠어요'),
        FeedTargetKind.comment => ('이 댓글을 지울까요?', '되돌릴 수 없어요.', '댓글을 지웠어요'),
        FeedTargetKind.story => ('이 스토리를 지울까요?', '되돌릴 수 없어요.', '스토리를 지웠어요'),
        FeedTargetKind.answer => ('이 답을 지울까요?', '답한 학생에게 알리지 않아요. 되돌릴 수 없어요.', '답을 지웠어요'),
      };
      // 댓글은 프로필에 모이지 않는다
      final what = isOfficial && target.kind != FeedTargetKind.comment ? '단체의 프로필과 피드에서 사라져요. 되돌릴 수 없어요.' : message;
      if (!await showConfirmDialog(context, title: title, message: what, confirmLabel: '지우기') || !context.mounted) {
        return;
      }
      if (!await attempt(context, () => repository.delete(target)) || !context.mounted) return;
      showNotice(context, done);
      onGone();
    case _Action.report:
      await askReport(context, (reason) => repository.report(target, reason));
    case _Action.block:
      await blockAuthor(context, ref, author.id, () => repository.blockAuthor(target), onGone, isOfficial: isOfficial);
  }
}

/// 묻고 나서 차단한다. 그 학생이나 단체([isOfficial])의 사진, 댓글, 스토리가 화면에서 바로 사라진다.
Future<void> blockAuthor(
  BuildContext context,
  WidgetRef ref,
  String authorId,
  Future<void> Function() block,
  VoidCallback onGone, {
  bool isOfficial = false,
}) async {
  final confirmed = await showConfirmDialog(
    context,
    title: isOfficial ? '이 계정을 차단할까요?' : '이 학생을 차단할까요?',
    message: isOfficial
        ? '이 단체의 사진과 스토리, 댓글이 보이지 않고 팔로우도 끊어요. 내 정보에서 언제든 풀 수 있어요.'
        : '서로의 사진과 스토리가 보이지 않아요. 내 정보에서 언제든 풀 수 있어요.',
    confirmLabel: '차단하기',
  );
  if (!confirmed || !context.mounted) return;
  if (!await attempt(context, block) || !context.mounted) return;
  ref.read(feedPostsProvider.notifier).removeWhere((post) => post.author.id == authorId);
  ref
    ..invalidate(storiesProvider)
    ..invalidate(feedCommentsProvider);
  if (isOfficial) {
    ref.invalidate(officialProfileProvider);
    // 단체의 이름으로 올린 학생 소식도 숨는다
    refreshStudentNews(ProviderScope.containerOf(context));
  }
  showNotice(context, '차단했어요');
  onGone();
}
