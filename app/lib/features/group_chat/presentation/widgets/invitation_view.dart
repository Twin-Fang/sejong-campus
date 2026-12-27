import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_haptics.dart';
import '../../../chat/presentation/pages/chat_list_page.dart' show chatIconPath;
import '../../../community/presentation/community_labels.dart';
import '../../group_chat_providers.dart';
import 'invitation_layout.dart';

/// 초대받은 팀 채팅방에 들어갈지 묻는다. QR을 찍은 뒤의 판과, 링크로 연 화면이 함께 쓴다.
class InvitationView extends ConsumerStatefulWidget {
  const InvitationView({super.key, required this.code, required this.onClose, required this.onJoined});

  final String code;
  final VoidCallback onClose;

  /// 들어간 채팅방의 id를 준다. 이미 들어가 있던 방이어도 부른다.
  final ValueChanged<String> onJoined;

  @override
  ConsumerState<InvitationView> createState() => _InvitationViewState();
}

class _InvitationViewState extends ConsumerState<InvitationView> {
  bool _busy = false;

  Future<void> _join() async {
    setState(() => _busy = true);
    String? roomId;
    await attempt(context, () async => roomId = await ref.read(groupChatRepositoryProvider).join(widget.code));
    if (!mounted) return;
    setState(() => _busy = false);
    if (roomId case final roomId?) {
      AppHaptics.success();
      widget.onJoined(roomId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(invitationProvider(widget.code));
    final invitation = async.value;
    final roomId = invitation?.roomId;
    return InvitationLayout(
      icon: chatIconPath,
      invitation: invitation == null
          ? null
          : (
              title: roomId == null ? '${invitation.name} 채팅방에 들어갈까요?' : '${invitation.name} 채팅방에 이미 들어와 있어요',
              message:
                  '${invitation.memberCount}명이 함께 있어요.'
                  '${roomId == null ? ' 들어가면 내 이름과 학과가 보여요.' : ''}',
            ),
      error: async.isLoading ? null : async.error,
      actionLabel: roomId == null ? '들어가기' : '대화 보기',
      onAction: _busy ? null : (roomId == null ? _join : () => widget.onJoined(roomId)),
      onClose: widget.onClose,
    );
  }
}
