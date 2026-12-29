import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/notice_toast.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/content_menu.dart' show askReport;
import '../../chat_providers.dart';
import '../../domain/entities/chat.dart';
import '../chat_icons.dart';
import '../providers/chat_room_provider.dart';
import 'chat_menu.dart';
import 'message_reactions.dart';

const _copyPath = 'M9 9h10v10H9ZM15 9V5H5v10h4';

enum _Action { copy, reply, pin, report }

/// 메시지를 길게 눌렀을 때 그 자리([near])에 뜨는 메뉴: 복사, 답장, 공지, 신고. 공감 줄이 따로 붙는다. 공지에서 내리는 것은 대화 위의 공지에서 한다.
/// 더 보낼 수 없는 방이면 [onReply]와 [onReact]가 null이고 답장과 공감이 없다. [reaction]은 내가 한 공감이고, 다시 고르면 거둔다.
Future<void> showMessageMenu(
  BuildContext context,
  WidgetRef ref,
  ChatRoomDetail detail,
  ChatMessage message,
  Rect near, {
  required VoidCallback? onReply,
  required ValueChanged<ChatReactionType?>? onReact,
  required ChatReactionType? reaction,
}) async {
  final notifier = ref.read(chatRoomProvider(message.roomId).notifier);
  final isPinned = detail.pin?.message.id == message.id;
  final isMine = message.senderId == detail.room.myParticipantId;
  final picked = await showChatMenu<Object>(
    context,
    near,
    [
      // 카드로 보이는 메시지의 글은 안내뿐이다
      if (message.text.isNotEmpty && message.game == null && message.quiz == null && message.shared == null)
        (_Action.copy, '복사', _copyPath),
      if (onReply != null) (_Action.reply, '답장', replyPath),
      if (!detail.room.closed && !isPinned) (_Action.pin, '공지', hornPath),
      if (message.senderId != null && !isMine) (_Action.report, '신고', alertPath),
    ],
    atEnd: isMine,
    panel: onReact == null ? null : ReactionPicker(mine: reaction),
  );
  if (picked == null || !context.mounted) return;
  switch (picked) {
    case final ChatReactionType type:
      onReact?.call(type == reaction ? null : type);
    case _Action.reply:
      onReply?.call();
    case _Action.pin:
      await attempt(context, () => notifier.pin(message));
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
