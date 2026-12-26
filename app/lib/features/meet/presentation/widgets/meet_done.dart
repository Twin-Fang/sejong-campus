import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/meet.dart';
import '../../meet_providers.dart';
import '../meet_labels.dart';

const _faceSize = 48.0;
const _personWidth = 64.0;

/// 시간을 정한 뒤의 방. 만든 사람은 다시 정할 수 있다.
class MeetDone extends ConsumerStatefulWidget {
  const MeetDone({super.key, required this.meet, required this.time, required this.onRefresh});

  final Meet meet;
  final MeetTime time;
  final Future<void> Function() onRefresh;

  @override
  ConsumerState<MeetDone> createState() => _MeetDoneState();
}

class _MeetDoneState extends ConsumerState<MeetDone> {
  bool _busy = false;

  Future<void> _reopen() async {
    final confirmed = await showConfirmDialog(
      context,
      title: '시간을 다시 정할까요?',
      message: '정한 시간이 풀리고, 참여한 사람이 되는 시간을 다시 고칠 수 있어요.',
      confirmLabel: '다시 정하기',
    );
    if (!confirmed || !mounted) return;
    setState(() => _busy = true);
    if (await attempt(context, () => ref.read(meetRepositoryProvider).reopen(widget.meet.id))) await widget.onRefresh();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (:date, :startTime, :endTime) = widget.time;
    final day = monthDay(DateTime.parse(date));
    final range = slotsIn(widget.time);
    final people = widget.meet.participants;
    final able = people.where((one) => one.canMeet(range)).toList();
    final others = people.where((one) => !able.contains(one)).toList();
    Widget part(List<Widget> children) => Padding(
      padding: const EdgeInsets.all(AppSpace.s20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ListView(
            children: [
              part([
                Text('약속 시간을 정했어요', style: textTheme.bodyMedium),
                const SizedBox(height: AppSpace.s4),
                Text(keepWords('$day ${weekdayOf(date)}요일'), style: textTheme.headlineMedium),
                Text('$startTime ~ $endTime', style: textTheme.headlineMedium?.copyWith(color: context.colors.fgBrand)),
              ]),
              const SectionGap(),
              AppRow(
                label: '할 일에도 넣었어요',
                description: keepWords('참여한 사람의 $day에 함께 보여요.'),
                padding: const EdgeInsets.all(AppSpace.s20),
                onTap: () => context.push('/todos?day=$date'),
              ),
              const SectionGap(),
              if (able.isNotEmpty)
                part([
                  Text(
                    keepWords(others.isEmpty ? '${able.length}명이 만나요' : '이 시간이 되는 사람 ${able.length}명'),
                    style: textTheme.titleLarge,
                  ),
                  const SizedBox(height: AppSpace.s12),
                  _People(able),
                ]),
              if (others.isNotEmpty)
                part([
                  Text('시간을 확인해 주세요', style: textTheme.titleLarge),
                  Text(keepWords('이 시간을 고르지 않은 사람이에요.'), style: textTheme.bodyMedium),
                  const SizedBox(height: AppSpace.s12),
                  _People(others),
                ]),
            ],
          ),
        ),
        if (widget.meet.isCreator)
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, AppSpace.s12),
            child: AppButton(label: '시간 다시 정하기', neutral: true, onPressed: _busy ? null : _reopen),
          ),
      ],
    );
  }
}

class _People extends StatelessWidget {
  const _People(this.people);

  final List<MeetParticipant> people;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpace.s8,
    runSpacing: AppSpace.s14,
    children: [
      for (final one in people)
        SizedBox(
          width: _personWidth,
          child: Column(
            spacing: AppSpace.s4,
            children: [
              AvatarImage(one.avatar, size: _faceSize),
              Text(
                one.isMe ? '나' : one.name,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ),
    ],
  );
}
