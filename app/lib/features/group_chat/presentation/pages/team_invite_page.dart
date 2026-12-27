import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../chat/presentation/providers/chat_room_provider.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/group_chat.dart';
import '../../group_chat_providers.dart';
import '../widgets/invite_board.dart';
import '../widgets/people_picker.dart';

/// 팀 채팅방에 부르기. 친구와 과목 사람을 고르거나 링크와 QR을 보인다.
class TeamInvitePage extends ConsumerWidget {
  const TeamInvitePage({super.key, required this.roomId});

  final String roomId;

  Future<void> _renew(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '새 링크로 바꿀까요?',
      message: '바꾸면 전에 보낸 링크와 QR로는 들어올 수 없어요.',
      confirmLabel: '바꾸기',
    );
    if (!confirmed || !context.mounted) return;
    final done = await attempt(context, () => ref.read(groupChatRepositoryProvider).renewInviteLink(roomId));
    if (!done || !context.mounted) return;
    ref.invalidate(inviteLinkProvider(roomId));
    showNotice(context, '새 링크로 바꿨어요');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(inviteLinkProvider(roomId));
    final link = currentOf(async);
    return BackScaffold(
      title: '초대하기',
      subtitle: ref.watch(chatRoomProvider(roomId)).detail?.room.title,
      body: async.hasError && !async.isLoading
          ? MessageView.error(async.error!, onRetry: () => ref.invalidate(inviteLinkProvider(roomId)))
          : InviteBoard(
              peopleLabel: '친구와 과목 사람 부르기',
              onPeople: () => context.push('/chat/$roomId/invite/people'),
              path: link?.path,
              qrLabel: '팀 채팅방 초대 QR',
              actions: [
                if (link?.renewable ?? false)
                  Center(
                    child: AppLinkButton(label: '새 링크로 바꾸기', onPressed: () => _renew(context, ref)),
                  ),
              ],
            ),
    );
  }
}

/// 이미 만든 팀 채팅방에 사람을 고른다.
class TeamPeoplePage extends ConsumerStatefulWidget {
  const TeamPeoplePage({super.key, required this.roomId});

  final String roomId;

  @override
  ConsumerState<TeamPeoplePage> createState() => _TeamPeoplePageState();
}

class _TeamPeoplePageState extends ConsumerState<TeamPeoplePage> {
  List<Candidate> _picked = const [];
  bool _busy = false;

  Future<void> _invite() async {
    setState(() => _busy = true);
    final done = await attempt(
      context,
      () => ref.read(groupChatRepositoryProvider).invite(widget.roomId, [for (final one in _picked) one.memberId]),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (!done) return;
    showNotice(context, '${_picked.length}명을 불렀어요');
    context.pop();
  }

  @override
  Widget build(BuildContext context) => BackScaffold(
    title: '사람 부르기',
    body: PeoplePicker(
      candidates: candidatesProvider(widget.roomId),
      picked: _picked,
      onChanged: (picked) => setState(() => _picked = picked),
      footer: [
        AppButton(
          label: _picked.isEmpty ? '부를 사람을 골라 주세요' : '${_picked.length}명 부르기',
          onPressed: _picked.isEmpty || _busy ? null : _invite,
        ),
      ],
    ),
  );
}
