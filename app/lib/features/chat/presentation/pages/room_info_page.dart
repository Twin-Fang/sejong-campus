import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/back_button.dart';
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
import '../widgets/chat_face.dart';
import '../widgets/message_menu.dart';
import '../widgets/room_menu.dart' show askToLeaveRoom;
import '../widgets/round_button.dart';

const _addPath = 'M12 5v14M5 12h14';
const _morePath = 'M6 12v.1M12 12v.1M18 12v.1';

// 신고할 메시지는 최근 것부터 이만큼 보인다
const _maxReportable = 20;

/// 방 정보: 알림, 약속 시간 정하기, 대화 상대와 초대와 차단, 신고, 나가기. 신고는 메시지 하나를 골라서 한다.
class RoomInfoPage extends ConsumerWidget {
  const RoomInfoPage({
    super.key,
    required this.opened,
    required this.title,
    required this.about,
    required this.invitePath,
    required this.meetPath,
    required this.leaveMessage,
    required this.onLeft,
  });

  /// 열 때의 방. 그 뒤에 바뀐 것은 대화방과 같은 곳에서 읽는다.
  final ChatRoomDetail opened;
  final String title;
  final String? about;

  // 할 수 없는 일이면 null이고 보이지 않는다
  final String? invitePath;
  final String? meetPath;
  final String? leaveMessage;

  /// 나간 뒤에 할 일. 이 화면은 이미 닫혀 있다.
  final VoidCallback onLeft;

  Future<void> _pickAndReport(BuildContext context, WidgetRef ref, ChatRoom room, List<ChatMessage> said) async {
    final message = await showChoiceSheet(
      context,
      title: '어떤 메시지를 신고할까요?',
      choices: [
        for (final it in said)
          (
            value: it,
            label: previewText(it),
            detail: [if (room.isGroup) it.sender, whenText(it.createdAt)].join(' · '),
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
    final done = await attempt(context, () => ref.read(chatRoomProvider(opened.room.id).notifier).block(person.id));
    if (done && context.mounted) showNotice(context, '차단했어요');
  }

  Future<void> _leave(BuildContext context, WidgetRef ref, String message) async {
    if (!await askToLeaveRoom(context, message) || !context.mounted) return;
    final notifier = ref.read(chatRoomProvider(opened.room.id).notifier);
    if (!await attempt(context, notifier.leave) || !context.mounted) return;
    showNotice(context, '채팅방에서 나갔어요');
    Navigator.pop(context);
    onLeft();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = chatRoomProvider(opened.room.id);
    final ChatRoomDetail(:room, :participants) = ref.watch(provider.select((state) => state.detail)) ?? opened;
    final said = [
      for (final message in ref.watch(provider.select((state) => state.messages)).reversed)
        if (!message.isNote && message.senderId != null && message.senderId != room.myParticipantId) message,
    ];
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    return Scaffold(
      backgroundColor: colors.bgBasement,
      appBar: AppBar(
        backgroundColor: colors.bgBasement,
        toolbarHeight: ChatSize.barHeight,
        leadingWidth: ChatSize.button + AppSpace.s16,
        leading: Align(
          alignment: Alignment.centerRight,
          child: IconButtonTheme(
            data: IconButtonThemeData(style: roundButtonStyle(context)),
            child: AppBackButton(onPressed: () => Navigator.pop(context)),
          ),
        ),
        actionsPadding: const EdgeInsets.only(right: AppSpace.s16),
        actions: [_MuteButton(roomId: room.id, muted: room.muted)],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          ChatSize.infoSide,
          ChatSize.infoTop,
          ChatSize.infoSide,
          MediaQuery.viewPaddingOf(context).bottom + AppSpace.s16,
        ),
        children: [
          Center(child: ChatFace(room, size: ChatSize.infoMainFace)),
          const SizedBox(height: AppSpace.s14),
          Semantics(
            header: true,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: textTheme.titleLarge?.copyWith(fontSize: ChatSize.infoTitle, height: 1.25),
            ),
          ),
          if (about case final about?)
            Text(about, textAlign: TextAlign.center, style: textTheme.bodyMedium?.copyWith(height: 1.35)),
          const SizedBox(height: AppSpace.s24),
          if (meetPath case final path?)
            _Card([_Row(icon: calendarPath, label: '약속 시간 정하기', onTap: () => context.push(path))]),
          _Card([
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.s14, AppSpace.s14, AppSpace.s14, AppSpace.s6),
              child: Text.rich(
                TextSpan(
                  text: '대화 상대 ',
                  children: [
                    TextSpan(
                      text: '${participants.length}',
                      semanticsLabel: '${participants.length}명',
                      style: TextStyle(fontWeight: AppFont.regular, color: colors.fgSubtle),
                    ),
                  ],
                ),
                style: textTheme.bodyLarge?.copyWith(
                  fontSize: ChatSize.infoHead,
                  height: 18 / 13,
                  fontWeight: AppFont.bold,
                ),
              ),
            ),
            if (invitePath case final path?) _InviteRow(onTap: () => context.push(path)),
            for (final one in participants)
              _Person(one, isMe: one.id == room.myParticipantId, onBlock: () => _block(context, ref, one)),
            const SizedBox(height: AppSpace.s10),
          ]),
          if (said.isNotEmpty || leaveMessage != null)
            _Card([
              if (said.isNotEmpty)
                _Row(
                  icon: alertPath,
                  label: '신고하기',
                  onTap: () => _pickAndReport(context, ref, room, [...said.take(_maxReportable)]),
                ),
              if (leaveMessage case final message?)
                _Row(
                  icon: doorPath,
                  label: '나가기',
                  color: colors.fgCritical,
                  onTap: () => _leave(context, ref, message),
                ),
            ]),
        ],
      ),
    );
  }
}

/// 옅은 바탕 위의 흰 카드.
class _Card extends StatelessWidget {
  const _Card(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: ChatSize.infoGap),
    child: Material(
      color: context.colors.bgFloating,
      borderRadius: BorderRadius.circular(ChatSize.infoRadius),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.label, required this.onTap, this.color});

  final String icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: ChatSize.infoRow),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
            child: Row(
              spacing: AppSpace.s10,
              children: [
                LineIcon(icon, size: 20, color: color),
                Expanded(
                  child: Text(label, style: _nameStyle(context)?.copyWith(color: color)),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// 대화 상대의 첫 줄. 사람 줄과 얼굴 자리를 맞춘다.
class _InviteRow extends StatelessWidget {
  const _InviteRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        child: _FaceRow(
          face: Container(
            width: ChatSize.infoFace,
            height: ChatSize.infoFace,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: context.colors.bgNeutralWeak,
              borderRadius: BorderRadius.circular(ChatSize.infoFace * ChatSize.faceRadius),
            ),
            child: const LineIcon(_addPath, size: 20),
          ),
          name: const TextSpan(text: '초대하기'),
        ),
      ),
    ),
  );
}

class _Person extends StatelessWidget {
  const _Person(this.person, {required this.isMe, required this.onBlock});

  final ChatParticipant person;
  final bool isMe;
  final VoidCallback onBlock;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return _FaceRow(
      face: ChatPortrait(person.avatar, size: ChatSize.infoFace),
      name: TextSpan(
        text: person.name,
        children: [
          if (person.badge case final badge?)
            TextSpan(
              text: keepWords('  $badge'),
              style: TextStyle(fontSize: AppFont.s12, fontWeight: AppFont.bold, color: colors.fgBrand),
            ),
          if (isMe || person.blocked)
            TextSpan(
              text: isMe ? '  나' : keepWords('  차단했어요'),
              style: TextStyle(fontSize: AppFont.s12, color: colors.fgSubtle),
            ),
        ],
      ),
      end: isMe || person.blocked
          ? null
          : IconButton(
              tooltip: '${person.name} 님 차단하기',
              onPressed: onBlock,
              icon: LineIcon(_morePath, size: 20, color: colors.fgMuted),
            ),
    );
  }
}

class _FaceRow extends StatelessWidget {
  const _FaceRow({required this.face, required this.name, this.end});

  final Widget face;
  final InlineSpan name;
  final Widget? end;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: ChatSize.infoRow),
    child: Padding(
      padding: const EdgeInsets.only(left: AppSpace.s14, right: AppSpace.s4),
      child: Row(
        spacing: AppSpace.s10,
        children: [
          face,
          Expanded(child: Text.rich(name, style: _nameStyle(context))),
          ?end,
        ],
      ),
    ),
  );
}

TextStyle? _nameStyle(BuildContext context) =>
    Theme.of(context).textTheme.bodyMedium
        ?.copyWith(fontSize: ChatSize.infoFont, height: 1.3, color: context.colors.fgNeutral);

/// 이 방의 알림을 켜고 끈다.
class _MuteButton extends ConsumerStatefulWidget {
  const _MuteButton({required this.roomId, required this.muted});

  final String roomId;
  final bool muted;

  @override
  ConsumerState<_MuteButton> createState() => _MuteButtonState();
}

class _MuteButtonState extends ConsumerState<_MuteButton> {
  bool _isChanging = false;

  Future<void> _change() async {
    final muted = !widget.muted;
    AppHaptics.select();
    setState(() => _isChanging = true);
    final notifier = ref.read(chatRoomProvider(widget.roomId).notifier);
    final done = await attempt(context, () => notifier.setMuted(muted: muted));
    if (!mounted) return;
    setState(() => _isChanging = false);
    if (done) showNotice(context, muted ? '이 채팅방의 알림을 껐어요' : '이 채팅방의 알림을 켰어요');
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: widget.muted ? '알림 켜기' : '알림 끄기',
    style: roundButtonStyle(context),
    onPressed: _isChanging ? null : _change,
    icon: LineIcon(widget.muted ? mutePath : bellPath, size: 22),
  );
}
