import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../domain/entities/chat.dart';
import '../chat_sizes.dart';
import 'unread_badge.dart';

/// 채팅 목록에서 고른 갈래. 둘 다 비어 있으면 모두다.
typedef ChatKind = ({ChatDomain? domain, bool unread});

const _kinds = <(ChatKind, String)>[
  ((domain: null, unread: false), '모두'),
  ((domain: null, unread: true), '안읽음'),
  ((domain: ChatDomain.course, unread: false), '과목'),
  ((domain: ChatDomain.team, unread: false), '팀'),
  ((domain: ChatDomain.gather, unread: false), '같이 하기'),
  ((domain: ChatDomain.friend, unread: false), '친구'),
  ((domain: ChatDomain.market, unread: false), '장터'),
  ((domain: ChatDomain.club, unread: false), '동아리'),
];

/// 갈래를 고르는 알약 칩. 다 들어가지 않으면 옆으로 민다. [unread]는 안 읽은 방의 수다.
class ChatKinds extends StatelessWidget {
  const ChatKinds({super.key, required this.selected, required this.unread, required this.onSelect});

  final ChatKind selected;
  final int unread;
  final ValueChanged<ChatKind> onSelect;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: ChatSize.listSide),
    child: Row(
      spacing: ChatSize.kindGap,
      children: [
        for (final (kind, label) in _kinds)
          Builder(
            builder: (context) => ChatKindChip(
              label: label,
              count: kind.unread ? unread : 0,
              isSelected: kind == selected,
              onTap: () {
                if (kind == selected) return;
                AppHaptics.select();
                onSelect(kind);
                // 바깥의 목록까지 움직이지 않게 이 줄만 옮긴다
                Scrollable.of(context).position.ensureVisible(
                  context.findRenderObject()!,
                  alignment: .5,
                  duration: AppMotion.of(context, AppMotion.normal),
                );
              },
            ),
          ),
      ],
    ),
  );
}

/// 갈래 하나. [count]가 있으면 옆에 적는다.
class ChatKindChip extends StatelessWidget {
  const ChatKindChip({super.key, required this.label, this.count = 0, required this.isSelected, required this.onTap});

  final String label;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isSelected,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          // 알약보다 누르는 칸이 위아래로 넓다
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: (ChatSize.button - ChatSize.kindHeight) / 2),
            child: Container(
              constraints: const BoxConstraints(minHeight: ChatSize.kindHeight),
              padding: const EdgeInsets.symmetric(horizontal: ChatSize.kindPadding),
              decoration: ShapeDecoration(
                color: isSelected ? colors.fgNeutral : colors.bgNeutralWeak,
                shape: const StadiumBorder(),
              ),
              child: Row(
                spacing: AppSpace.s4,
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontSize: ChatSize.kindFont,
                      fontWeight: isSelected ? AppFont.bold : AppFont.semibold,
                      color: isSelected ? AppColors.onSolid : colors.fgNeutral,
                    ),
                  ),
                  if (count > 0) UnreadBadge(count, label: '방 $count개', size: ChatSize.kindBadge),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
