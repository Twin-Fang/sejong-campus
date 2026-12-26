import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/notice_toast.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/choice_sheet.dart';
import '../../../community/presentation/widgets/content_menu.dart' show askReport;
import '../../chat_providers.dart';
import '../../domain/entities/chat.dart';
import '../chat_labels.dart';
import '../providers/chat_room_provider.dart';

enum _Action { reply, pin, unpin, copy, report }

/// 메시지를 길게 눌렀을 때: 답장하기, 공지로 고정하기, 글 복사하기, 신고하기.
/// 더 보낼 수 없는 방이면 [onReply]가 null이고 답장이 없다.
Future<void> showMessageMenu(
  BuildContext context,
  WidgetRef ref,
  ChatRoomDetail detail,
  ChatMessage message, {
  required VoidCallback? onReply,
}) async {
  final notifier = ref.read(chatRoomProvider(message.roomId).notifier);
  final isPinned = detail.pin?.message.id == message.id;
  final action = await showChoiceSheet<_Action>(
    context,
    title: '이 메시지를 어떻게 할까요?',
    message: previewText(message).characters.take(80).toString(),
    choices: [
      if (onReply != null) (value: _Action.reply, label: '답장하기', detail: null),
      if (!detail.room.closed)
        isPinned
            ? (value: _Action.unpin, label: '공지에서 내리기', detail: null)
            : (value: _Action.pin, label: '공지로 고정하기', detail: null),
      if (message.text.isNotEmpty) (value: _Action.copy, label: '글 복사하기', detail: null),
      if (message.senderId != null && message.senderId != detail.room.myParticipantId)
        (value: _Action.report, label: '신고하기', detail: null),
    ],
  );
  if (action == null || !context.mounted) return;
  switch (action) {
    case _Action.reply:
      onReply?.call();
    case _Action.pin:
      await attempt(context, () => notifier.pin(message));
    case _Action.unpin:
      await attempt(context, notifier.unpin);
    case _Action.copy:
      await Clipboard.setData(ClipboardData(text: message.text));
      if (context.mounted) showNotice(context, '글을 복사했어요');
    case _Action.report:
      await reportMessage(context, ref, message);
  }
}

/// 까닭을 고르고 신고한다.
Future<void> reportMessage(BuildContext context, WidgetRef ref, ChatMessage message) {
  final repository = ref.read(chatRepositoryProvider);
  return askReport(context, (reason) => repository.report(message, reason));
}
