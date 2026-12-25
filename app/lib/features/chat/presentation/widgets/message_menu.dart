import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/notice_toast.dart';
import '../../../community/domain/entities/moderation.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/choice_sheet.dart';
import '../../chat_providers.dart';
import '../../domain/entities/chat.dart';
import '../chat_labels.dart';
import '../providers/chat_room_provider.dart';

enum _Action { pin, unpin, copy, report }

/// 메시지를 길게 눌렀을 때: 공지로 고정하기, 글 복사하기, 신고하기.
Future<void> showMessageMenu(BuildContext context, WidgetRef ref, ChatRoomDetail detail, ChatMessage message) async {
  final notifier = ref.read(chatRoomProvider(message.roomId).notifier);
  final isPinned = detail.pin?.message.id == message.id;
  final action = await showChoiceSheet<_Action>(
    context,
    title: '이 메시지를 어떻게 할까요?',
    message: previewText(message).characters.take(80).toString(),
    choices: [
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
Future<void> reportMessage(BuildContext context, WidgetRef ref, ChatMessage message) async {
  final reason = await showChoiceSheet(
    context,
    title: '왜 신고해요?',
    message: '누가 신고했는지는 다른 학생에게 알리지 않아요.',
    choices: [for (final reason in ReportReason.values) (value: reason, label: reason.label, detail: null)],
  );
  if (reason == null || !context.mounted) return;
  final sent = await attempt(context, () => ref.read(chatRepositoryProvider).report(message, reason));
  if (sent && context.mounted) showNotice(context, '신고했어요. 확인할게요.');
}
