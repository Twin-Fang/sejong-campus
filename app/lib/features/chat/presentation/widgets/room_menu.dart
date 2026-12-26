import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/choice_sheet.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/chat.dart';
import '../chat_labels.dart';
import '../providers/chat_room_provider.dart';
import 'message_menu.dart';

const _morePath = 'M6 12v.1M12 12v.1M18 12v.1';

// 신고할 메시지는 최근 것부터 이만큼 보인다
const _maxReportable = 20;

enum _Action { people, invite, meet, report, block, leave }

/// 채팅방의 점 세 개: 함께 있는 사람, 초대, 약속 시간 정하기, 알림, 신고, 차단, 나가기. 신고는 메시지 하나를 골라서 한다.
class RoomMenu extends ConsumerWidget {
  const RoomMenu({
    super.key,
    required this.detail,
    required this.invitePath,
    required this.meetPath,
    required this.leaveMessage,
    required this.onLeft,
  });

  final ChatRoomDetail detail;

  /// 사람을 부르는 화면. 부를 수 없는 방이면 null이다.
  final String? invitePath;

  /// 약속을 만드는 화면. 만들 수 없는 방이면 null이다.
  final String? meetPath;

  /// 나가면 어떻게 되는지. 방이 딸린 서비스가 정하고, 스스로 나갈 수 없는 방이면 null을 준다.
  final String? Function() leaveMessage;
  final VoidCallback onLeft;

  ChatRoom get _room => detail.room;

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final others = [
      for (final one in detail.participants)
        if (one.id != _room.myParticipantId && !one.blocked) one,
    ];
    final said = [
      for (final message in ref.read(chatRoomProvider(_room.id)).messages.reversed)
        if (!message.isNote && message.senderId != null && message.senderId != _room.myParticipantId) message,
    ];
    final leaving = leaveMessage();
    final action = await showChoiceSheet<_Action>(
      context,
      title: '무엇을 할까요?',
      leading: _MuteRow(roomId: _room.id),
      choices: [
        if (_room.isGroup) (value: _Action.people, label: '함께 있는 사람', detail: '${_room.memberCount}명'),
        if (invitePath != null) (value: _Action.invite, label: '초대하기', detail: null),
        if (meetPath != null) (value: _Action.meet, label: '약속 시간 정하기', detail: null),
        if (said.isNotEmpty) (value: _Action.report, label: '신고하기', detail: null),
        if (others.isNotEmpty) (value: _Action.block, label: _room.isGroup ? '차단하기' : '이 학생 차단하기', detail: null),
        if (leaving != null) (value: _Action.leave, label: '채팅방 나가기', detail: null),
      ],
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case _Action.people:
        await _showPeople(context);
      case _Action.invite:
        await context.push(invitePath!);
      case _Action.meet:
        await context.push(meetPath!);
      case _Action.report:
        await _pickAndReport(context, ref, [...said.take(_maxReportable)]);
      case _Action.block:
        await _block(context, ref, others);
      case _Action.leave:
        await _leave(context, ref, leaving!);
    }
  }

  Future<void> _showPeople(BuildContext context) => showAppBottomSheet<void>(
    context,
    builder: (context) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s8),
          child: Text('함께 있는 사람 ${_room.memberCount}', style: Theme.of(context).textTheme.titleLarge),
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final one in detail.participants)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s8),
                  child: Row(
                    spacing: AppSpace.s12,
                    children: [
                      AvatarImage(one.avatar, size: 44),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(one.name, style: Theme.of(context).textTheme.bodyLarge),
                            // 여러 동아리를 맡으면 표시가 길어 이름 아래에 적는다
                            if (_room.isOfficial && one.badge != null)
                              Text(keepWords(one.badge!), style: Theme.of(context).textTheme.bodyMedium),
                          ],
                        ),
                      ),
                      Text(
                        [
                          if (!_room.isOfficial) ?one.badge,
                          if (one.id == _room.myParticipantId) '나',
                          if (one.blocked) '차단했어요',
                        ].join(' · '),
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s16, AppSpace.s20, AppSpace.s16),
          child: AppButton(label: '닫기', neutral: true, onPressed: () => Navigator.pop(context)),
        ),
      ],
    ),
  );

  Future<void> _pickAndReport(BuildContext context, WidgetRef ref, List<ChatMessage> said) async {
    final message = await showChoiceSheet(
      context,
      title: '어떤 메시지를 신고할까요?',
      choices: [
        for (final it in said)
          (
            value: it,
            label: previewText(it),
            detail: [if (_room.isGroup) it.sender, whenText(it.createdAt)].join(' · '),
          ),
      ],
    );
    if (message != null && context.mounted) await reportMessage(context, ref, message);
  }

  Future<void> _block(BuildContext context, WidgetRef ref, List<ChatParticipant> others) async {
    final person = _room.isGroup
        ? await showChoiceSheet(
            context,
            title: '누구를 차단할까요?',
            choices: [for (final one in others) (value: one, label: one.name, detail: null)],
          )
        : others.first;
    if (person == null || !context.mounted) return;
    final confirmed = await showConfirmDialog(
      context,
      title: '이 학생을 차단할까요?',
      message: '${person.name} 님의 메시지와 글, 댓글이 보이지 않아요. 내 정보에서 언제든 풀 수 있어요.',
      confirmLabel: '차단하기',
    );
    if (!confirmed || !context.mounted) return;
    final done = await attempt(context, () => ref.read(chatRoomProvider(_room.id).notifier).block(person.id));
    if (done && context.mounted) showNotice(context, '차단했어요');
  }

  Future<void> _leave(BuildContext context, WidgetRef ref, String message) async {
    final confirmed = await showConfirmDialog(context, title: '채팅방에서 나갈까요?', message: message, confirmLabel: '나가기');
    if (!confirmed || !context.mounted) return;
    if (!await attempt(context, ref.read(chatRoomProvider(_room.id).notifier).leave) || !context.mounted) return;
    showNotice(context, '채팅방에서 나갔어요');
    onLeft();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      IconButton(tooltip: '채팅방 더 보기', onPressed: () => _open(context, ref), icon: const LineIcon(_morePath, size: 20));
}

/// 이 방의 알림을 켜고 끈다. 창을 닫지 않고 바로 바뀐다.
class _MuteRow extends ConsumerStatefulWidget {
  const _MuteRow({required this.roomId});

  final String roomId;

  @override
  ConsumerState<_MuteRow> createState() => _MuteRowState();
}

class _MuteRowState extends ConsumerState<_MuteRow> {
  bool? _changing;

  Future<void> _change(bool on) async {
    setState(() => _changing = on);
    await attempt(context, () => ref.read(chatRoomProvider(widget.roomId).notifier).setMuted(muted: !on));
    if (mounted) setState(() => _changing = null);
  }

  @override
  Widget build(BuildContext context) {
    final muted = ref.watch(chatRoomProvider(widget.roomId).select((state) => state.detail?.room.muted ?? false));
    return AppSwitchRow(
      label: '채팅 알림',
      value: _changing ?? !muted,
      padding: EdgeInsets.zero,
      onChanged: _changing == null ? _change : null,
    );
  }
}
