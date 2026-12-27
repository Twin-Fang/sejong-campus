import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/choice_sheet.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/chat.dart';
import '../chat_icons.dart';
import '../chat_labels.dart';
import '../chat_sizes.dart';
import '../providers/chat_room_provider.dart';
import 'chat_face.dart';
import 'chat_theme.dart';
import 'message_menu.dart';
import 'round_button.dart';

const _addPath = 'M12 5v14M5 12h14';
const _listPath = 'M5 7h14M5 12h14M5 17h14';
const _morePath = 'M6 12v.1M12 12v.1M18 12v.1';

// 신고할 메시지는 최근 것부터 이만큼 보인다
const _maxReportable = 20;

/// 채팅방에서 나갈지 묻는다. "나가기"를 누르면 true다. [message]는 나가면 어떻게 되는지다.
Future<bool> askToLeaveRoom(BuildContext context, String message) =>
    showConfirmDialog(context, title: '채팅방에서 나갈까요?', message: message, confirmLabel: '나가기');

/// 채팅방의 줄 세 개: 오른쪽에서 나오는 서랍을 연다. 초대, 약속 시간 정하기, 대화 상대와 차단, 신고, 나가기, 알림이 있다.
/// 신고는 메시지 하나를 골라서 한다.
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
    final said = [
      for (final message in ref.read(chatRoomProvider(_room.id)).messages.reversed)
        if (!message.isNote && message.senderId != null && message.senderId != _room.myParticipantId) message,
    ];
    final leaving = leaveMessage();
    FocusManager.instance.primaryFocus?.unfocus();
    // 서랍은 고른 일을 돌려주고 닫힌다
    final action = await showGeneralDialog<VoidCallback>(
      context: context,
      barrierDismissible: true,
      barrierLabel: '서랍 닫기',
      transitionDuration: AppMotion.of(context, AppMotion.normal),
      transitionBuilder: (_, animation, _, child) => SlideTransition(
        position: animation.drive(
          Tween(begin: const Offset(1, 0), end: Offset.zero).chain(CurveTween(curve: AppMotion.enter)),
        ),
        child: child,
      ),
      pageBuilder: (_, _, _) => ChatTheme(
        child: _Drawer(
          detail: detail,
          onInvite: invitePath == null ? null : () => context.push(invitePath!),
          onMeet: meetPath == null ? null : () => context.push(meetPath!),
          onReport: said.isEmpty ? null : () => _pickAndReport(context, ref, [...said.take(_maxReportable)]),
          onBlock: (person) => _block(context, ref, person),
          onLeave: leaving == null ? null : () => _leave(context, ref, leaving),
        ),
      ),
    );
    if (context.mounted) action?.call();
  }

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

  Future<void> _block(BuildContext context, WidgetRef ref, ChatParticipant person) async {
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
    if (!await askToLeaveRoom(context, message) || !context.mounted) return;
    if (!await attempt(context, ref.read(chatRoomProvider(_room.id).notifier).leave) || !context.mounted) return;
    showNotice(context, '채팅방에서 나갔어요');
    onLeft();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => IconButton(
    tooltip: '채팅방 서랍 열기',
    style: roundButtonStyle(context),
    onPressed: () => _open(context, ref),
    icon: const LineIcon(_listPath, size: 22),
  );
}

class _Drawer extends StatelessWidget {
  const _Drawer({
    required this.detail,
    required this.onInvite,
    required this.onMeet,
    required this.onReport,
    required this.onBlock,
    required this.onLeave,
  });

  final ChatRoomDetail detail;

  // 할 수 없는 일이면 null이고 보이지 않는다
  final VoidCallback? onInvite;
  final VoidCallback? onMeet;
  final VoidCallback? onReport;
  final ValueChanged<ChatParticipant> onBlock;
  final VoidCallback? onLeave;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (:room, :participants, pin: _) = detail;
    Widget row(String icon, String label, VoidCallback onTap) => InkWell(
      onTap: () => Navigator.pop(context, onTap),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: ChatSize.drawerRow),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
          child: Row(
            spacing: AppSpace.s12,
            children: [
              LineIcon(icon, size: 22),
              Expanded(
                child: Text(
                  label,
                  style: textTheme.bodyLarge?.copyWith(fontSize: AppFont.s15, fontWeight: AppFont.regular),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Align(
      alignment: Alignment.centerRight,
      child: FractionallySizedBox(
        widthFactor: ChatSize.drawer,
        heightFactor: 1,
        child: GestureDetector(
          excludeFromSemantics: true,
          // 오른쪽으로 밀어 닫는다
          onHorizontalDragEnd: (details) {
            if ((details.primaryVelocity ?? 0) > 300) Navigator.pop(context);
          },
          child: Material(
            color: context.colors.bgFloating,
            child: SafeArea(
              left: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(AppSpace.s16, AppSpace.s16, AppSpace.s16, AppSpace.s12),
                    child: Semantics(
                      header: true,
                      child: Text(
                        room.peer == null ? room.title : shortName(room.peer!),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleLarge?.copyWith(fontSize: ChatSize.barTitle),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: EdgeInsets.zero,
                      children: [
                        if (onInvite case final onInvite?) row(_addPath, '초대하기', onInvite),
                        if (onMeet case final onMeet?) row(calendarPath, '약속 시간 정하기', onMeet),
                        const Divider(),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(AppSpace.s16, AppSpace.s16, AppSpace.s16, AppSpace.s4),
                          child: Text.rich(
                            TextSpan(
                              text: '대화 상대 ',
                              children: [
                                TextSpan(
                                  text: '${participants.length}',
                                  semanticsLabel: '${participants.length}명',
                                  style: TextStyle(fontWeight: AppFont.regular, color: context.colors.fgSubtle),
                                ),
                              ],
                            ),
                            style: textTheme.bodyLarge?.copyWith(fontSize: AppFont.s14),
                          ),
                        ),
                        for (final one in participants) _person(context, one),
                        const SizedBox(height: AppSpace.s8),
                        const Divider(),
                        if (onReport case final onReport?) row(alertPath, '신고하기', onReport),
                      ],
                    ),
                  ),
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6, vertical: AppSpace.s4),
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        onLeave == null
                            ? const SizedBox.shrink()
                            : _FootButton(icon: doorPath, label: '나가기', onTap: () => Navigator.pop(context, onLeave)),
                        _MuteButton(roomId: room.id),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _person(BuildContext context, ChatParticipant one) {
    final room = detail.room;
    final isMe = one.id == room.myParticipantId;
    final style = Theme.of(context).textTheme.bodyMedium;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: ChatSize.drawerRow),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s16, AppSpace.s4, AppSpace.s4, AppSpace.s4),
        child: Row(
          spacing: AppSpace.s10,
          children: [
            ChatPortrait(one.avatar, size: ChatSize.drawerFace),
            Expanded(
              child: Text.rich(
                TextSpan(
                  text: one.name,
                  children: [
                    if (one.badge case final badge?)
                      TextSpan(
                        text: '  $badge',
                        style: TextStyle(
                          fontSize: AppFont.s12,
                          fontWeight: AppFont.bold,
                          color: context.colors.fgBrand,
                        ),
                      ),
                    if (isMe || one.blocked)
                      TextSpan(
                        text: isMe ? '  나' : '  차단했어요',
                        style: TextStyle(fontSize: AppFont.s12, color: context.colors.fgSubtle),
                      ),
                  ],
                ),
                style: style?.copyWith(height: 1.35, color: context.colors.fgNeutral),
              ),
            ),
            if (!isMe && !one.blocked)
              IconButton(
                tooltip: '${one.name} 님 차단하기',
                onPressed: () => Navigator.pop(context, () => onBlock(one)),
                icon: LineIcon(_morePath, size: 20, color: context.colors.fgMuted),
              ),
          ],
        ),
      ),
    );
  }
}

/// 서랍 맨 아래의 단추.
class _FootButton extends StatelessWidget {
  const _FootButton({required this.icon, required this.label, required this.onTap});

  final String icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: onTap,
    style: TextButton.styleFrom(
      foregroundColor: context.colors.fgMuted,
      minimumSize: const Size.square(ChatSize.button),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10),
      textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: AppFont.s14, fontWeight: AppFont.regular),
    ),
    icon: LineIcon(icon, size: 20, color: context.colors.fgMuted),
    label: Text(label),
  );
}

/// 이 방의 알림을 켜고 끈다. 서랍을 닫지 않고 바로 바뀐다.
class _MuteButton extends ConsumerStatefulWidget {
  const _MuteButton({required this.roomId});

  final String roomId;

  @override
  ConsumerState<_MuteButton> createState() => _MuteButtonState();
}

class _MuteButtonState extends ConsumerState<_MuteButton> {
  bool _isChanging = false;

  Future<void> _change({required bool muted}) async {
    AppHaptics.select();
    setState(() => _isChanging = true);
    await attempt(context, () => ref.read(chatRoomProvider(widget.roomId).notifier).setMuted(muted: muted));
    if (mounted) setState(() => _isChanging = false);
  }

  @override
  Widget build(BuildContext context) {
    final muted = ref.watch(chatRoomProvider(widget.roomId).select((state) => state.detail?.room.muted ?? false));
    return MergeSemantics(
      child: Semantics(
        toggled: !muted,
        child: _FootButton(
          icon: muted ? mutePath : bellPath,
          label: muted ? '알림 꺼짐' : '알림 켜짐',
          onTap: _isChanging ? null : () => _change(muted: !muted),
        ),
      ),
    );
  }
}
