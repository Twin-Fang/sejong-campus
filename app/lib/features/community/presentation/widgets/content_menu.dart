import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../community_providers.dart';
import '../../domain/entities/moderation.dart';
import '../community_labels.dart';
import 'choice_sheet.dart';

const morePath = 'M6 12v.1M12 12v.1M18 12v.1';

enum _Action {
  edit('고치기'),
  delete('지우기'),
  report('신고하기'),
  block('이 학생 차단하기');

  const _Action(this.label);

  final String label;
}

/// 신고하는 이유를 묻고 [send]로 보낸다.
Future<void> askReport(BuildContext context, Future<void> Function(ReportReason reason) send) async {
  final reason = await showChoiceSheet(
    context,
    title: '왜 신고해요?',
    message: '누가 신고했는지는 다른 학생에게 알리지 않아요.',
    choices: [for (final reason in ReportReason.values) (value: reason, label: reason.label, detail: null)],
  );
  if (reason == null || !context.mounted) return;
  if (!await attempt(context, () => send(reason)) || !context.mounted) return;
  showNotice(context, '신고했어요. 확인할게요.');
}

/// 글이나 댓글의 점 세 개. 내 것이면 고치기와 지우기, 남의 것이면 신고와 차단이 나온다.
/// [onGone]은 지우거나 차단해서 더 볼 수 없을 때 부른다.
class ContentMenu extends ConsumerWidget {
  const ContentMenu({
    super.key,
    required this.target,
    required this.mine,
    required this.anonymous,
    required this.onEdit,
    required this.onGone,
    this.onDelete,
    this.deleteMessage,
    this.iconSize = 20,
  });

  final CommunityTarget target;
  final bool mine;
  final bool anonymous;

  /// 더 고칠 수 없는 글이면 null이고 고치기가 나오지 않는다.
  final VoidCallback? onEdit;
  final VoidCallback onGone;

  /// 지우는 방법이 따로 있는 글(장터)에만 준다.
  final Future<void> Function()? onDelete;

  /// 지우면 어떻게 되는지. 없으면 글과 댓글의 말이다.
  final String? deleteMessage;

  final double iconSize;

  bool get _isPost => target.kind == TargetKind.post;

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final action = await showChoiceSheet(
      context,
      title: '무엇을 할까요?',
      choices: [
        for (final action
            in mine ? [if (onEdit != null) _Action.edit, _Action.delete] : [_Action.report, _Action.block])
          (value: action, label: action.label, detail: null),
      ],
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case _Action.edit:
        onEdit!();
      case _Action.delete:
        await _delete(context, ref);
      case _Action.report:
        final repository = ref.read(communityRepositoryProvider);
        await askReport(context, (reason) => repository.report(target, reason));
      case _Action.block:
        await _block(context, ref);
    }
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDialog(
      context,
      title: _isPost ? '이 글을 지울까요?' : '이 댓글을 지울까요?',
      message: deleteMessage ?? (_isPost && onDelete == null ? '글에 달린 댓글도 함께 지워요. 되돌릴 수 없어요.' : '되돌릴 수 없어요.'),
      confirmLabel: '지우기',
    );
    if (!confirmed || !context.mounted) return;
    final repository = ref.read(communityRepositoryProvider);
    if (!await attempt(context, onDelete ?? () => repository.delete(target)) || !context.mounted) return;
    showNotice(context, _isPost ? '글을 지웠어요' : '댓글을 지웠어요');
    onGone();
  }

  Future<void> _block(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '이 학생을 차단할까요?',
      message: '이 학생이 ${anonymous ? '익명으로 쓴' : '익명이 아닌 이름으로 쓴'} 글과 댓글이 보이지 않아요. 내 정보에서 언제든 풀 수 있어요.',
      confirmLabel: '차단하기',
    );
    if (!confirmed || !context.mounted) return;
    final repository = ref.read(communityRepositoryProvider);
    if (!await attempt(context, () => repository.blockAuthor(target)) || !context.mounted) return;
    showNotice(context, '차단했어요');
    onGone();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return IconButton(
      tooltip: _isPost ? '글 더 보기' : '댓글 더 보기',
      onPressed: () => _open(context, ref),
      icon: LineIcon(morePath, size: iconSize, color: context.colors.fgSubtle),
    );
  }
}
