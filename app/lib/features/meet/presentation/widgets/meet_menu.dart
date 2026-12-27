import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/choice_sheet.dart';
import '../../../friend/presentation/widgets/student_row.dart';
import '../../domain/entities/meet.dart';
import '../../meet_providers.dart';

const _morePath = 'M6 12v.1M12 12v.1M18 12v.1';

enum _Action { people, invite, edit, end }

/// 약속의 점 세 개: 함께하는 사람, 초대하기. 만든 사람은 고치고 지우고, 참여한 사람은 나간다.
class MeetMenu extends ConsumerWidget {
  const MeetMenu({super.key, required this.meet});

  final Meet meet;

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final action = await showChoiceSheet<_Action>(
      context,
      title: '무엇을 할까요?',
      choices: [
        (value: _Action.people, label: '함께하는 사람', detail: '${meet.participants.length}명'),
        (value: _Action.invite, label: '초대하기', detail: null),
        if (meet.isCreator) (value: _Action.edit, label: '약속 고치기', detail: null),
        (value: _Action.end, label: meet.isCreator ? '약속 지우기' : '약속에서 나가기', detail: null),
      ],
    );
    if (action == null || !context.mounted) return;
    switch (action) {
      case _Action.people:
        await _showPeople(context);
      case _Action.invite:
        await context.push('/meets/${meet.id}/invite');
      case _Action.edit:
        await context.push('/meets/${meet.id}/edit');
      case _Action.end:
        await _end(context, ref);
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
          child: Text('${meet.participants.length}명이 함께해요', style: Theme.of(context).textTheme.titleLarge),
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final one in meet.participants)
                StudentRow(
                  avatar: one.avatar,
                  name: one.isMe ? '${one.name} (나)' : one.name,
                  about: one.responded ? '시간을 골랐어요' : '아직 고르기 전이에요',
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

  Future<void> _end(BuildContext context, WidgetRef ref) async {
    final mine = meet.isCreator, repository = ref.read(meetRepositoryProvider);
    final confirmed = await showConfirmDialog(
      context,
      title: mine ? '약속을 지울까요?' : '약속에서 나갈까요?',
      message: mine ? '모두가 고른 시간도 함께 지워지고 되돌릴 수 없어요.' : '내가 고른 시간은 지워져요. 초대 링크로 다시 들어올 수 있어요.',
      confirmLabel: mine ? '지우기' : '나가기',
    );
    if (!confirmed || !context.mounted) return;
    if (!await attempt(context, () => mine ? repository.delete(meet.id) : repository.leave(meet.id))) return;
    if (!context.mounted) return;
    showNotice(context, mine ? '약속을 지웠어요' : '약속에서 나갔어요', kind: NoticeKind.undone);
    context.canPop() ? context.pop() : context.go('/meets');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      IconButton(tooltip: '약속 더 보기', onPressed: () => _open(context, ref), icon: const LineIcon(_morePath, size: 20));
}
