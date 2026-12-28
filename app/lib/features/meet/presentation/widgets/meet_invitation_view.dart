import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_haptics.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../group_chat/presentation/widgets/invitation_layout.dart';
import '../../meet_providers.dart';
import '../meet_labels.dart';

/// 초대받은 약속에 들어갈지 묻는다. QR을 찍은 뒤의 판과, 링크로 연 화면이 함께 쓴다.
class MeetInvitationView extends ConsumerStatefulWidget {
  const MeetInvitationView({super.key, required this.code, required this.onClose, required this.onJoined});

  final String code;
  final VoidCallback onClose;

  /// 들어간 방의 id를 준다. 이미 들어가 있던 방이면 묻지 않고 바로 부른다.
  final ValueChanged<String> onJoined;

  @override
  ConsumerState<MeetInvitationView> createState() => _MeetInvitationViewState();
}

class _MeetInvitationViewState extends ConsumerState<MeetInvitationView> {
  bool _busy = false;

  Future<void> _join() async {
    setState(() => _busy = true);
    String? meetId;
    await attempt(context, () async => meetId = await ref.read(meetRepositoryProvider).join(widget.code));
    if (!mounted) return;
    setState(() => _busy = false);
    if (meetId case final meetId?) {
      AppHaptics.success();
      widget.onJoined(meetId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = meetInvitationProvider(widget.code);
    ref.listen(provider, (_, next) {
      if (next.value?.meetId case final meetId? when !next.isLoading) widget.onJoined(meetId);
    });
    final async = ref.watch(provider);
    final found = async.value;
    return InvitationLayout(
      icon: clockPath,
      invitation: found == null || found.meetId != null
          ? null
          : (
              title: '${found.name}에 함께할까요?',
              message:
                  '${found.creatorName} 님이 만들었고 ${found.participantCount}명이 있어요. '
                  '들어가면 내 이름과 프로필 사진이나 캐릭터, 내가 고른 시간이 보여요.',
            ),
      error: async.isLoading ? null : async.error,
      actionLabel: '들어가기',
      onAction: _busy ? null : _join,
      onClose: widget.onClose,
    );
  }
}
