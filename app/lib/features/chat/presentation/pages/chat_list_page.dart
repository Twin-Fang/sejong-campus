import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../community/presentation/widgets/community_gate.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/chat.dart';
import '../chat_labels.dart';
import '../providers/chat_rooms_provider.dart';
import '../widgets/chat_face.dart';

const _mutePath = 'M8 6.700A5.500 5.500 0 0 1 17.500 11v3.500M6.500 11v5.500L5 18h12M10.500 20.500h3M4.500 4.500l15 15';

const chatIconPath =
    'M5 5h14a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1h-8l-5 3v-3H5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1ZM8.5 11v.1M12 11v.1M15.5 11v.1';

/// [domain]의 채팅 목록. 채팅이 있는 서비스의 탭이 된다. [empty]는 비었을 때 그 서비스가 하는 안내다.
class ChatListPage extends StatelessWidget {
  const ChatListPage({super.key, required ChatDomain this.domain, required Widget this.empty})
    : only = null,
      footer = null;

  /// 모든 서비스의 채팅을 한곳에 모은 목록. [only]가 있으면 그 서비스의 것만 보인다. [footer]는 방 아래에 이어진다.
  const ChatListPage.all({super.key, required this.only, required this.empty, this.footer}) : domain = null;

  final ChatDomain? domain;
  final ChatDomain? only;
  final Widget? empty;
  final Widget? footer;

  // 채팅은 커뮤니티 이용에 동의해야 쓸 수 있다
  @override
  Widget build(BuildContext context) => CommunityGate(
    failed: '채팅을 불러오지 못했어요',
    builder: (_) => _Rooms(domain: domain, only: only, empty: empty, footer: footer),
  );
}

class _Rooms extends ConsumerWidget {
  const _Rooms({required this.domain, required this.only, required this.empty, required this.footer});

  final ChatDomain? domain;
  final ChatDomain? only;
  final Widget? empty;
  final Widget? footer;

  Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(chatRoomsProvider(domain).notifier).refresh();
    } catch (error) {
      if (context.mounted) showErrorNotice(context, errorMessageOf(error));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final found = ref.watch(chatRoomsProvider(domain));
    final received = found.isReloading ? null : found.value;
    final rooms = only == null ? received : received?.where((room) => room.domain == only).toList();
    if (rooms == null) {
      return found.hasError && !found.isLoading
          ? Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
              child: MessageView.error(found.error!, onRetry: () => ref.invalidate(chatRoomsProvider(domain))),
            )
          : const SkeletonList(row: SkeletonRow(leading: 48, lines: [.5, .8, .4]));
    }
    return RefreshIndicator(
      onRefresh: () => _refresh(context, ref),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (rooms.isNotEmpty) ...[
            SliverList.separated(
              itemCount: rooms.length,
              separatorBuilder: (_, _) => const Divider(indent: AppSpace.s20, endIndent: AppSpace.s20),
              itemBuilder: (_, index) => _RoomRow(rooms[index], isMixed: domain == null),
            ),
            if (footer != null) const SliverToBoxAdapter(child: SectionGap()),
          ],
          if (footer != null) SliverToBoxAdapter(child: footer),
          if (rooms.isEmpty && empty != null)
            SliverFillRemaining(hasScrollBody: false, child: empty)
          else
            // 떠 있는 하단 메뉴에 가리지 않게 끝을 비운다
            SliverToBoxAdapter(child: SizedBox(height: AppSpace.s24 + MediaQuery.paddingOf(context).bottom)),
        ],
      ),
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
    final small = textTheme.labelSmall?.copyWith(color: colors.fgMuted);
    Widget line(String text, TextStyle? style) =>
        Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
    return MergeSemantics(
      child: InkWell(
        onTap: () => context.push('/chat/${room.id}'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s14),
          child: Row(
            spacing: AppSpace.s14,
            children: [
              ChatFace(room, size: 48),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      spacing: AppSpace.s6,
                      children: [
                        Flexible(child: line(roomName(room), textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold))),
                        if (room.isOfficial)
                          Text(
                            room.label ?? '',
                            style: textTheme.labelSmall?.copyWith(color: colors.fgBrand, fontWeight: AppFont.bold),
                          ),
                        if (room.isGroup)
                          Text(
                            '${room.memberCount}',
                            semanticsLabel: '${room.memberCount}명',
                            style: textTheme.bodyMedium?.copyWith(color: colors.fgSubtle),
                          ),
                        if (room.muted)
                          Semantics(
                            label: '알림 꺼짐',
                            child: LineIcon(_mutePath, size: 16, color: colors.fgSubtle),
                          ),
                      ],
                    ),
                    if (last != null)
                      line(
                        roomPreview(room, last),
                        textTheme.bodyMedium?.copyWith(fontSize: AppFont.s15, color: colors.fgNeutral),
                      ),
                    line(isMixed ? mixedLabel(room) : roomLabel(room), small),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: AppSpace.s4,
                children: [
                  Text(
                    last == null ? '' : roomTimeText(last.createdAt),
                    style: small?.copyWith(color: colors.fgSubtle),
                  ),
                  Visibility(
                    visible: room.unreadCount > 0,
                    // 읽어도 시각의 자리가 움직이지 않게 한다
                    maintainSize: true,
                    maintainAnimation: true,
                    maintainState: true,
                    child: _UnreadCount(room.unreadCount),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UnreadCount extends StatelessWidget {
  const _UnreadCount(this.count);

  final int count;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 22),
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s6, vertical: AppSpace.s2),
    decoration: BoxDecoration(color: context.colors.fgBrand, borderRadius: BorderRadius.circular(AppSpace.s24)),
    child: Text(
      count > 99 ? '99+' : '$count',
      semanticsLabel: '읽지 않은 메시지 $count개',
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.onSolid, fontWeight: AppFont.bold),
    ),
  );
}
