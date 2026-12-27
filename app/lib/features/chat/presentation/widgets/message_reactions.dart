import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_svg.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../domain/entities/chat.dart';
import '../chat_labels.dart';
import '../chat_sizes.dart';
import '../providers/chat_room_provider.dart';
import 'chat_face.dart';
import 'chat_theme.dart';

({String name, String icon}) _lookOf(ChatReactionType type) => switch (type) {
  ChatReactionType.heart => (name: '하트', icon: 'heart'),
  ChatReactionType.thumbsUp => (name: '엄지', icon: 'thumbs_up'),
  ChatReactionType.check => (name: '확인', icon: 'check'),
  ChatReactionType.laugh => (name: '웃음', icon: 'laugh'),
  ChatReactionType.surprised => (name: '놀람', icon: 'surprised'),
  ChatReactionType.sad => (name: '슬픔', icon: 'sad'),
};

class _ReactionIcon extends StatelessWidget {
  const _ReactionIcon(this.type, {required this.size});

  final ChatReactionType type;
  final double size;

  @override
  Widget build(BuildContext context) => AppSvg('assets/icons/reaction/${_lookOf(type).icon}.svg', height: size);
}

/// 길게 누른 메뉴에 붙는 공감 줄. 고르면 메뉴가 그 공감으로 닫힌다. [mine]은 이미 한 공감이다.
class ReactionPicker extends StatelessWidget {
  const ReactionPicker({super.key, required this.mine});

  final ChatReactionType? mine;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: ChatSize.menuRow,
    child: Row(
      children: [
        for (final type in ChatReactionType.values)
          Expanded(
            child: Semantics(
              button: true,
              selected: type == mine,
              label: '${_lookOf(type).name} 공감',
              child: InkResponse(
                radius: ChatSize.menuRow / 2,
                onTap: () => Navigator.pop(context, type),
                child: Center(
                  child: Container(
                    width: ChatSize.reactionPicked,
                    height: ChatSize.reactionPicked,
                    alignment: Alignment.center,
                    decoration: type == mine
                        ? BoxDecoration(
                            shape: BoxShape.circle,
                            color: context.colors.bgBrandWeak,
                            border: Border.all(color: context.colors.fgBrand),
                          )
                        : null,
                    child: _ReactionIcon(type, size: ChatSize.reactionPick),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// 말풍선 아래에 달린 공감. 누르면 같은 공감을 하거나 거두고, 길게 누르면 누가 했는지 보인다.
class MessageReactions extends StatelessWidget {
  const MessageReactions({
    super.key,
    required this.message,
    required this.reactions,
    required this.room,
    required this.onReact,
    required this.canReact,
  });

  final ChatMessage message;
  final ChatReactions reactions;
  final ChatRoom room;

  /// 공감하거나, null이면 거둔다.
  final ValueChanged<ChatReactionType?> onReact;

  /// 아니면 내 공감을 거두는 것만 된다.
  final bool canReact;

  void _showReactors(BuildContext context) {
    AppHaptics.select();
    showAppBottomSheet<void>(
      context,
      builder: (_) => ChatTheme(
        child: _ReactorSheet(message: message, room: room),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ChatReactions(:counts, :mine) = reactions;
    final isMyMessage = message.senderId == room.myParticipantId;
    final isShown = counts.isNotEmpty && !message.isNote;
    final duration = AppMotion.of(context, AppMotion.fast);
    final pills = !isShown
        ? const SizedBox(width: double.infinity)
        : Padding(
            padding: EdgeInsets.fromLTRB(
              isMyMessage ? ChatSize.side : ChatSize.side + ChatSize.face + ChatSize.faceGap,
              ChatSize.reactionGap,
              ChatSize.side,
              0,
            ),
            child: Wrap(
              alignment: isMyMessage ? WrapAlignment.end : WrapAlignment.start,
              spacing: ChatSize.reactionGap,
              runSpacing: ChatSize.reactionGap,
              children: [
                for (final MapEntry(key: type, value: count) in counts.entries)
                  _Pill(
                    key: ValueKey(type),
                    type: type,
                    count: count,
                    isMine: type == mine,
                    onTap: type == mine
                        ? () => onReact(null)
                        : canReact
                        ? () => onReact(type)
                        : null,
                    onHold: () => _showReactors(context),
                  ),
              ],
            ),
          );
    // 길이가 0이면 AnimatedSize가 배치하는 중에 다시 배치하려다 오류를 낸다
    if (duration == Duration.zero) return pills;
    // 달리고 사라질 때 아래의 말이 갑자기 밀리지 않게 한다
    return AnimatedSize(duration: duration, curve: AppMotion.enter, alignment: Alignment.topCenter, child: pills);
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    super.key,
    required this.type,
    required this.count,
    required this.isMine,
    required this.onTap,
    required this.onHold,
  });

  final ChatReactionType type;
  final int count;
  final bool isMine;
  final VoidCallback? onTap;
  final VoidCallback onHold;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tap = onTap;
    return Semantics(
      container: true,
      excludeSemantics: true,
      button: tap != null,
      label: '${_lookOf(type).name} $count명${isMine ? ', 내가 공감함' : ''}',
      onTapHint: isMine ? '공감 취소하기' : '나도 공감하기',
      onLongPressHint: '누가 공감했는지 보기',
      onTap: tap,
      onLongPress: onHold,
      child: Material(
        color: isMine ? colors.bgBrandWeak : colors.bgNeutralWeak,
        shape: StadiumBorder(side: BorderSide(color: isMine ? colors.fgBrand : colors.bgNeutralWeak)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: tap == null
              ? null
              : () {
                  AppHaptics.select();
                  tap();
                },
          onLongPress: onHold,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: ChatSize.reactionLeast.width,
              minHeight: ChatSize.reactionLeast.height,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: ChatSize.reactionGap,
                children: [
                  _ReactionIcon(type, size: ChatSize.reactionIcon),
                  Text(
                    '$count',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontSize: ChatSize.reactionFont,
                      height: 16 / 12,
                      fontWeight: isMine ? AppFont.bold : AppFont.regular,
                      color: isMine ? colors.fgBrand : colors.fgMuted,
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
}

/// 공감한 사람. 먼저 한 사람부터다.
class _ReactorSheet extends ConsumerWidget {
  const _ReactorSheet({required this.message, required this.room});

  final ChatMessage message;
  final ChatRoom room;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final provider = chatReactorsProvider(message);
    final reactors = ref.watch(provider);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text('공감한 사람', style: textTheme.titleLarge)),
          const SizedBox(height: AppSpace.s8),
          ...switch (reactors) {
            AsyncValue(:final value?) => [
              for (final one in value)
                MergeSemantics(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: ChatSize.drawerRow),
                    child: Row(
                      spacing: AppSpace.s12,
                      children: [
                        SenderFace(name: one.name, avatar: one.avatar, size: ChatSize.drawerFace),
                        Expanded(
                          child: Text(
                            one.participantId == room.myParticipantId ? '나' : senderName(room, one.name),
                            style: textTheme.bodyLarge?.copyWith(fontSize: AppFont.s15),
                          ),
                        ),
                        Semantics(
                          label: _lookOf(one.type).name,
                          child: _ReactionIcon(one.type, size: ChatSize.reactionPick),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
            AsyncValue(hasError: true, isLoading: false) => [
              SectionFailed('누가 공감했는지 불러오지 못했어요', onRetry: () => ref.invalidate(provider)),
            ],
            _ => const [Skeleton(height: ChatSize.drawerRow)],
          },
        ],
      ),
    );
  }
}
