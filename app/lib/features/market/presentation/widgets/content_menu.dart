import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../domain/entities/market_community.dart';
import '../../market_providers.dart';
import 'option_sheet.dart';

const _morePath = 'M6 12v.1M12 12v.1M18 12v.1';

enum _Action { edit, delete, report, block }

/// 요청이 실패하면 서버가 알려 준 까닭을 띄운다. 성공했는지를 돌려준다.
Future<bool> attempt(BuildContext context, Future<void> Function() request) async {
  try {
    await request();
    return true;
  } catch (error) {
    if (context.mounted) showErrorNotice(context, errorMessageOf(error));
    return false;
  }
}

/// 글이나 댓글의 점 세 개. 내 것이면 고치기와 지우기, 남의 것이면 신고와 차단이 나온다.
/// [onGone]은 지우거나 차단해서 더 볼 수 없을 때 부른다.
class ContentMenu extends ConsumerWidget {
  const ContentMenu({
    super.key,
    required this.target,
    required this.id,
    required this.mine,
    required this.anonymous,
    required this.onDelete,
    required this.onGone,
    this.onEdit,
  });

  final CommunityTarget target;
  final String id;
  final bool mine;
  final bool anonymous;
  final Future<void> Function() onDelete;
  final VoidCallback onGone;
  final VoidCallback? onEdit;

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final noun = target.label;
    final action = await showOptionSheet<_Action>(
      context,
      title: '무엇을 할까요?',
      options: [
        if (mine) ...[
          if (onEdit != null) (_Action.edit, '고치기'),
          (_Action.delete, '지우기'),
        ] else ...[
          (_Action.report, '신고하기'),
          (_Action.block, '이 학생 차단하기'),
        ],
      ],
    );
    if (action == null || !context.mounted) return;
    final repository = ref.read(marketRepositoryProvider);
    Future<void> run(Future<void> Function() request, String done, [VoidCallback? after]) async {
      if (!await attempt(context, request) || !context.mounted) return;
      showNotice(context, done);
      after?.call();
    }

    switch (action) {
      case _Action.edit:
        onEdit!();
      case _Action.delete:
        final confirmed = await showConfirmDialog(
          context,
          title: '이 $noun을 지울까요?',
          message: target == CommunityTarget.post ? '글에 달린 댓글도 함께 지워요. 되돌릴 수 없어요.' : '되돌릴 수 없어요.',
          confirmLabel: '지우기',
        );
        if (confirmed && context.mounted) await run(onDelete, '$noun을 지웠어요', onGone);
      case _Action.report:
        final reason = await showOptionSheet<ReportReason>(
          context,
          title: '왜 신고해요?',
          message: '누가 신고했는지는 다른 학생에게 알리지 않아요.',
          options: [for (final reason in ReportReason.values) (reason, reason.label)],
        );
        if (reason == null || !context.mounted) return;
        await run(() => repository.report(target, id, reason), '신고했어요. 관리자가 확인할게요.');
      case _Action.block:
        final name = anonymous ? '익명으로 쓴' : '익명이 아닌 이름으로 쓴';
        final confirmed = await showConfirmDialog(
          context,
          title: '이 학생을 차단할까요?',
          message: '이 학생이 $name 글과 댓글이 보이지 않아요. 차단은 웹의 내 정보에서 풀 수 있어요.',
          confirmLabel: '차단하기',
        );
        if (confirmed && context.mounted) await run(() => repository.block(target, id), '차단했어요', onGone);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => IconButton(
    tooltip: '${target.label} 더 보기',
    onPressed: () => _open(context, ref),
    icon: const LineIcon(_morePath, size: 20),
  );
}
