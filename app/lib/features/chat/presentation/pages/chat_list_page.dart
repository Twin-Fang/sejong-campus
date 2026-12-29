import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../community/presentation/community_labels.dart' show attempt;
import '../../../community/presentation/widgets/community_gate.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/chat.dart';
import '../chat_icons.dart';
import '../chat_labels.dart';
import '../chat_sizes.dart';
import '../providers/chat_rooms_provider.dart';
import '../widgets/chat_face.dart';
import '../widgets/chat_kinds.dart';
import '../widgets/chat_menu.dart';
import '../widgets/chat_theme.dart';
import '../widgets/room_menu.dart' show askToLeaveRoom;
import '../widgets/swipe_actions.dart';
import '../widgets/unread_badge.dart';
import 'chat_room_page.dart' show ChatService;

const chatIconPath =
    'M5 5h14a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1h-8l-5 3v-3H5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1ZM8.5 11v.1M12 11v.1M15.5 11v.1';

/// [domain]의 채팅 목록. 채팅이 있는 서비스의 탭이 된다. [empty]는 비었을 때 그 서비스가 하는 안내다.
class ChatListPage extends StatelessWidget {
  const ChatListPage({super.key, required ChatDomain this.domain, required this.serviceOf, required Widget this.empty})
    : only = null,
      footer = null;

  /// 모든 서비스의 채팅을 한곳에 모은 목록. [only]의 것만 보인다. [footer]는 방 아래에 이어진다.
  const ChatListPage.all({
    super.key,
    required ChatKind this.only,
    required this.serviceOf,
    required this.empty,
    this.footer,
  }) : domain = null;

  final ChatDomain? domain;
  final ChatKind? only;

  /// 방의 종류(kind)에 맞는 서비스. 나가면 어떻게 되는지를 안다.
  final ChatService Function(String kind) serviceOf;
  final Widget? empty;
  final Widget? footer;

  // 채팅은 커뮤니티 이용에 동의해야 쓸 수 있다
  @override
  Widget build(BuildContext context) => CommunityGate(
    failed: '채팅을 불러오지 못했어요',
    builder: (_) => ChatTheme(
      child: _Rooms(domain: domain, only: only, serviceOf: serviceOf, empty: empty, footer: footer),
    ),
  );
}

class _Rooms extends ConsumerStatefulWidget {
  const _Rooms({
    required this.domain,
    required this.only,
    required this.serviceOf,
    required this.empty,
    required this.footer,
  });

  final ChatDomain? domain;
  final ChatKind? only;
  final ChatService Function(String kind) serviceOf;
  final Widget? empty;
  final Widget? footer;

  @override
  ConsumerState<_Rooms> createState() => _RoomsState();
}

class _RoomsState extends ConsumerState<_Rooms> {
  /// 옆으로 밀어 단추가 나온 방.
  final _open = ValueNotifier<String?>(null);

  @override
  void dispose() {
    _open.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    try {
      await ref.read(chatRoomsProvider(widget.domain).notifier).refresh();
    } catch (error) {
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
  }

  void _mute(ChatRoom room) =>
      attempt(context, () => ref.read(chatRoomsProvider(widget.domain).notifier).setMuted(room, muted: !room.muted));

  Future<void> _leave(ChatRoom room) async {
    final message = widget.serviceOf(room.kind).leaveMessage(ref, room);
    if (message == null || !await askToLeaveRoom(context, message) || !mounted) return;
    if (!await attempt(context, () => ref.read(chatRoomsProvider(widget.domain).notifier).leave(room)) || !mounted) {
      return;
    }
    showNotice(context, '채팅방에서 나갔어요');
    widget.serviceOf(room.kind).onLeft?.call(ref, room);
  }

  Widget _row(ChatRoom room) {
    final colors = context.colors;
    final actions = <SwipeAction>[
      (
        label: room.muted ? '알림 켜기' : '알림 끄기',
        icon: room.muted ? bellPath : mutePath,
        color: colors.bgNeutralWeak,
        ink: colors.fgNeutral,
        onTap: () => _mute(room),
      ),
      // 세종캠퍼스와 이야기하는 방에서는 스스로 나갈 수 없다
      if (!room.isOfficial)
        (label: '나가기', icon: doorPath, color: colors.fgBrand, ink: AppColors.onSolid, onTap: () => _leave(room)),
    ];
    return SwipeActions(
      key: ValueKey(room.id),
      id: room.id,
      open: _open,
      actions: actions,
      child: HoldSpot(
        onHold: (near) async => (await showChatMenu(context, near, [
          for (final action in actions) (action.onTap, action.label, action.icon),
        ]))?.call(),
        child: _RoomRow(room, isMixed: widget.domain == null),
      ),
    );
  }

  bool _isShown(ChatRoom room) => switch (widget.only) {
    null => true,
    (:final domain, :final unread) => (domain == null || room.domain == domain) && (!unread || room.unreadCount > 0),
  };

  @override
  Widget build(BuildContext context) {
    final _Rooms(:domain, :empty, :footer) = widget;
    final found = ref.watch(chatRoomsProvider(domain));
    final received = found.isReloading ? null : found.value;
    final rooms = received?.where(_isShown).toList();
    if (rooms == null) {
      return found.hasError && !found.isLoading
          ? Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
              child: MessageView.error(found.error!, onRetry: () => ref.invalidate(chatRoomsProvider(domain))),
            )
          : const SkeletonList(row: SkeletonRow(leading: 48, lines: [.5, .8]));
    }
    return AppRefreshView(
      onRefresh: _refresh,
      slivers: [
        if (rooms.isNotEmpty) ...[
          SliverList.builder(itemCount: rooms.length, itemBuilder: (_, index) => _row(rooms[index])),
          if (footer != null) const SliverToBoxAdapter(child: SectionGap()),
        ],
        if (footer != null) SliverToBoxAdapter(child: footer),
        if (rooms.isEmpty && empty != null)
          SliverFillRemaining(hasScrollBody: false, child: empty)
        else
          // 떠 있는 하단 메뉴에 가리지 않게 끝을 비운다
          SliverToBoxAdapter(child: SizedBox(height: AppSpace.s24 + MediaQuery.paddingOf(context).bottom)),
      ],
    );
  }
}

class _RoomRow extends StatelessWidget {
  const _RoomRow(this.room, {required this.isMixed});

  final ChatRoom room;

  /// 여러 서비스의 방이 섞인 목록이라 어느 서비스인지도 적는다.
  final bool isMixed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final last = room.lastMessage;
    final tag = roomTag(room, isMixed: isMixed);
    final faint = textTheme.bodyMedium?.copyWith(height: 1.35, color: colors.fgSubtle);
    // 장터의 1:1은 상대의 이름이 가려져 있어, 글 제목이 있어야 어떤 거래인지 안다
    final about = room.domain == ChatDomain.market && !room.isGroup ? room.title : null;
    Widget line(String text, TextStyle? style, {int lines = 1}) =>
        Text(text, maxLines: lines, overflow: TextOverflow.ellipsis, style: style);
    return MergeSemantics(
      child: InkWell(
        onTap: () => context.push('/chat/${room.id}'),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: ChatSize.rowHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: ChatSize.listSide, vertical: ChatSize.rowPadding),
            child: Row(
              spacing: AppSpace.s12,
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: ChatSize.listFaceGap,
                    children: [
                      ChatFace(room, size: ChatSize.listFace),
                      Expanded(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: ChatSize.listFace),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                spacing: AppSpace.s4,
                                children: [
                                  Flexible(
                                    child: line(
                                      roomName(room),
                                      textTheme.bodyLarge?.copyWith(fontSize: ChatSize.listName, height: 1.35),
                                    ),
                                  ),
                                  if (room.isGroup && room.domain != ChatDomain.support)
                                    Text(
                                      '${room.memberCount}',
                                      semanticsLabel: '${room.memberCount}명',
                                      style: faint?.copyWith(fontSize: ChatSize.listCount),
                                    ),
                                  if (room.muted)
                                    Semantics(
                                      label: '알림 꺼짐',
                                      child: LineIcon(mutePath, size: ChatSize.listMute, color: colors.fgSubtle),
                                    ),
                                  if (tag != null)
                                    ConstrainedBox(
                                      constraints: const BoxConstraints(maxWidth: ChatSize.listTagWidth),
                                      child: line(tag, faint?.copyWith(fontSize: ChatSize.listTag)),
                                    ),
                                ],
                              ),
                              if (last != null)
                                line(
                                  roomPreview(room, last),
                                  textTheme.bodyMedium?.copyWith(
                                    fontSize: ChatSize.listPreview,
                                    height: ChatSize.listPreviewLine,
                                  ),
                                  lines: about == null ? 2 : 1,
                                ),
                              if (about != null) line(about, faint?.copyWith(fontSize: ChatSize.listTag)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      last == null ? '' : roomTimeText(last.createdAt),
                      style: faint?.copyWith(fontSize: ChatSize.listTime),
                    ),
                    Visibility(
                      visible: room.unreadCount > 0,
                      // 읽어도 시각의 자리가 움직이지 않게 한다
                      maintainSize: true,
                      maintainAnimation: true,
                      maintainState: true,
                      child: UnreadBadge(room.unreadCount, label: '읽지 않은 메시지 ${room.unreadCount}개'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
