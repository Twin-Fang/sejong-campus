import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/links/share_text.dart';
import '../../../../core/new_id.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../chat/chat_providers.dart';
import '../../../chat/domain/entities/chat.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/choice_sheet.dart';
import '../../../group_chat/domain/entities/group_chat.dart';
import '../../../group_chat/presentation/widgets/invite_board.dart';
import '../../../group_chat/presentation/widgets/people_picker.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/meet.dart';
import '../../meet_providers.dart';
import '../meet_labels.dart';
import '../widgets/meet_gone.dart';

/// 약속에 부르기: 사람 고르기, 링크와 QR, 채팅방에 링크 보내기. 팀이나 같이 하기의 채팅방에서 만들러 왔으면([roomId]) 그 방에 바로 보낸다.
class MeetInvitePage extends ConsumerStatefulWidget {
  const MeetInvitePage({super.key, required this.id, required this.roomId});

  final String id;
  final String? roomId;

  @override
  ConsumerState<MeetInvitePage> createState() => _MeetInvitePageState();
}

class _MeetInvitePageState extends ConsumerState<MeetInvitePage> {
  bool _busy = false;

  Future<void> _send(Meet meet, ChatRoom room) async {
    setState(() => _busy = true);
    final done = await attempt(
      context,
      () => ref
          .read(chatRepositoryProvider)
          .send(room.id, OutgoingMessage(clientMessageId: newId(), content: inviteText(meet))),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (done) showNotice(context, '${room.title}에 링크를 보냈어요');
  }

  Future<void> _pickRoom(Meet meet, List<ChatRoom> rooms) async {
    final room = await showChoiceSheet<ChatRoom>(
      context,
      title: '어느 채팅방에 보낼까요?',
      choices: [for (final room in rooms) (value: room, label: room.title, detail: '${room.memberCount}명')],
    );
    if (room != null && mounted) await _send(meet, room);
  }

  void _openMeet() => context.canPop() ? context.pop() : context.go('/meets/${widget.id}');

  @override
  Widget build(BuildContext context) {
    final provider = meetProvider(widget.id);
    final async = ref.watch(provider);
    final meet = currentOf(async);
    if (meet == null && async.hasError && !async.isLoading) {
      return BackScaffold(
        title: '초대하기',
        body: isMeetGone(async.error)
            ? MeetGone(onClose: () => context.canPop() ? context.pop() : context.go('/meets'))
            : MessageView.error(async.error!, title: '약속을 불러오지 못했어요', onRetry: () => ref.invalidate(provider)),
      );
    }
    // 받지 못하면 보내기 단추만 없다. 링크를 복사해서 보낼 수 있다
    final rooms = currentOf(ref.watch(meetTeamRoomsProvider)) ?? const [];
    final from = rooms.where((room) => room.id == widget.roomId).firstOrNull;
    return BackScaffold(
      title: '초대하기',
      subtitle: meet?.name,
      onBack: context.canPop() ? null : _openMeet,
      body: InviteBoard(
        peopleLabel: '친구와 채팅방 학생 부르기',
        onPeople: () => context.push('/meets/${widget.id}/invite/people'),
        path: meet?.invitePath,
        qrLabel: '약속 초대 QR',
        actions: [
          if (meet != null) ...[
            if (rooms.isNotEmpty)
              AppButton(
                label: '${from?.title ?? '채팅방'}에 링크 보내기',
                neutral: true,
                onPressed: _busy
                    ? null
                    : from == null
                    ? () => _pickRoom(meet, rooms)
                    : () => _send(meet, from),
              ),
            AppButton(label: '다른 앱으로 공유하기', neutral: true, onPressed: () => shareText(inviteText(meet))),
            Center(
              child: AppLinkButton(
                label: meet.me?.responded ?? false ? '약속 보기' : '내 시간 고르러 가기',
                arrow: true,
                onPressed: _openMeet,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 약속에 부를 학생을 친구, 과목 채팅방, 팀 채팅방에서 고른다.
class MeetPeoplePage extends ConsumerStatefulWidget {
  const MeetPeoplePage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<MeetPeoplePage> createState() => _MeetPeoplePageState();
}

class _MeetPeoplePageState extends ConsumerState<MeetPeoplePage> {
  List<Candidate> _picked = const [];
  bool _busy = false;

  Future<void> _invite() async {
    setState(() => _busy = true);
    final done = await attempt(
      context,
      () => ref.read(meetRepositoryProvider).invite(widget.id, [for (final one in _picked) one.memberId]),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (!done) return;
    showNotice(context, '${_picked.length}명을 불렀어요');
    context.canPop() ? context.pop() : context.go('/meets/${widget.id}');
  }

  @override
  Widget build(BuildContext context) => BackScaffold(
    title: '사람 부르기',
    body: PeoplePicker(
      candidates: meetCandidatesProvider(widget.id),
      hasTeams: true,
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
