import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../chat/domain/entities/chat.dart';
import '../../../chat/presentation/providers/chat_room_provider.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/gathering.dart';
import '../gather_labels.dart';
import '../providers/gather_data_providers.dart';
import 'gather_fields.dart' show nextPath;

/// 채팅방 위에 붙는 글 요약. 만나는 시각이 있으면 때와 곳을, 없으면 약속 시간 정하기를 보인다.
/// 지웠거나 볼 수 없는 글이면 요약 없이 대화만 보인다.
class GatherStrip extends ConsumerWidget {
  const GatherStrip({super.key, required this.room});

  final ChatRoom room;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 참여, 나가기, 때와 곳이 바뀐 것은 방에 안내로 남는다. 안내가 올 때마다 글도 다시 받는다
    ref.listen(
      chatRoomProvider(room.id).select((state) => state.messages.where((it) => it.isNote).lastOrNull?.id),
      (_, _) => ref.invalidate(gatherDetailProvider(room.targetId)),
    );
    final item = ref.watch(gatherDetailProvider(room.targetId)).value?.item;
    if (item == null) return const SizedBox.shrink();
    final isMeeting = item.type.isMeeting;
    final about = _About(
      icon: isMeeting ? item.type.icon : calendarPath,
      title: isMeeting ? '${whenText(item.deadline)} · ${item.place}' : '언제 만날지 정해 보세요',
      message: isMeeting ? _fareOf(item) ?? item.type.label : '수업 시간은 미리 빼 드려요',
      hasArrow: isMeeting,
      onTap: () => context.push('$gatherPath/${item.id}'),
    );
    final meet = _MeetButton(onPressed: () => context.push('/meets/new?room=${room.id}'));
    // 큰 글자에서는 단추가 글을 밀어내지 않게 아래에 둔다
    final isLarge = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return Container(
      color: context.colors.bgNeutralWeak,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s6),
      child: isMeeting
          ? about
          : isLarge
          ? Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [about, meet])
          : Row(
              spacing: AppSpace.s12,
              children: [
                Expanded(child: about),
                meet,
              ],
            ),
    );
  }

  String? _fareOf(Gathering item) {
    final fare = item.fare, people = item.participantCount;
    if (item.type != GatherType.taxi || fare == null) return null;
    return ['예상 ${wonText(fare)}', if (people > 1) '$people명이면 한 사람 ${wonText(shareOf(fare, people))}'].join(' · ');
  }
}

class _About extends StatelessWidget {
  const _About({
    required this.icon,
    required this.title,
    required this.message,
    required this.hasArrow,
    required this.onTap,
  });

  final String icon;
  final String title;
  final String message;
  final bool hasArrow;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Semantics(
        button: true,
        hint: '글 보기',
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              spacing: AppSpace.s12,
              children: [
                LineIcon(icon, size: 22),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        keepWords(title),
                        style: textTheme.bodyLarge?.copyWith(fontSize: AppFont.s15, fontWeight: AppFont.bold),
                      ),
                      Text(keepWords(message), style: textTheme.labelSmall?.copyWith(color: context.colors.fgMuted)),
                    ],
                  ),
                ),
                if (hasArrow) LineIcon(nextPath, size: 20, color: context.colors.fgSubtle),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MeetButton extends StatelessWidget {
  const _MeetButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      minimumSize: const Size(64, 44),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s14),
      textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: AppFont.s14),
      backgroundColor: context.colors.fgNeutral,
      foregroundColor: AppColors.onSolid,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r3)),
    ),
    child: const Text('약속 시간 정하기'),
  );
}
