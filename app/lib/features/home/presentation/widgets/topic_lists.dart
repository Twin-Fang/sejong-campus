import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../campus_guide/domain/entities/freshman_tip.dart';
import '../../../notice/domain/entities/notice.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../../notice/presentation/widgets/loadable.dart';
import '../../../saves/presentation/widgets/save_button.dart';
import '../../domain/entities/home_layout.dart';
import '../providers/home_data_providers.dart';
import '../providers/retry_student.dart';
import '../providers/week_provider.dart';
import 'home_section.dart';
import 'open_section.dart';

const _first = 3;

/// 한 분야나 우리 학과에서 지금 신청할 수 있는 공지. 첫 구역의 오늘에 나온 공지는 뺀다.
class TopicNoticeList extends ConsumerWidget {
  const TopicNoticeList({super.key, required this.topic});

  final HomeTopic topic;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = topicNoticesProvider(topic);
    return Loadable(
      value: ref.watch(provider),
      onRetry: () => retryStudent(ref, provider),
      builder: (found) {
        final rows = _notToday(ref, found);
        if (rows.isEmpty) {
          if (topic == HomeTopic.open) return const SectionNote('새 공지가 올라오면 여기에 보여 드릴게요.');
          return EmptyTopic(
            topic == HomeTopic.department ? '우리 학과에 신청할 수 있는 공지가 올라오면 여기에 보여요.' : '${topic.label} 공지가 새로 올라오면 여기에 보여요.',
          );
        }
        return _MoreRows([for (final notice in rows) OpenNoticeRow(notice, trailing: SaveButton(notice: notice))]);
      },
    );
  }
}

/// 첫 구역의 오늘에 나온 공지와 이미 닫힌 공지를 뺀다.
List<Notice> _notToday(WidgetRef ref, List<Notice> notices) {
  final today = {for (final item in ref.watch(weekProvider).days.first.items) item.noticeId};
  return [
    for (final notice in notices)
      if (!today.contains(notice.id) && !isClosedToday(notice)) notice,
  ];
}

/// 글이 없는 주제. [text]로 알리고, 홈이 비어 보이지 않게 지금 신청할 수 있는 다른 공지를 보인다.
class EmptyTopic extends ConsumerWidget {
  const EmptyTopic(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 덤으로 보이는 것이라 받지 못하면 안내만 둔다
    final others = _notToday(ref, ref.watch(topicNoticesProvider(HomeTopic.open)).value ?? const []);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionNote(text),
        if (others.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s24),
          Text('지금 신청할 수 있는 다른 공지', style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold)),
          const SizedBox(height: AppSpace.s4),
          for (final notice in others.take(_first)) OpenNoticeRow(notice, trailing: SaveButton(notice: notice)),
        ],
      ],
    );
  }
}

/// 지금 모집하는 연구실.
class LabRecruitList extends ConsumerWidget {
  const LabRecruitList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Loadable(
      value: ref.watch(labRecruitsProvider),
      onRetry: () => retryStudent(ref, labRecruitsProvider),
      builder: (rows) {
        if (rows.isEmpty) return const EmptyTopic('연구실에서 모집 글을 올리면 여기에 보여요.');
        return _MoreRows([
          for (final row in rows)
            _TextRow(
              title: row.title,
              detail: '${row.professor} 교수님 연구실',
              accent: row.endsOn == null ? null : leftLabel(row.endsOn),
              onTap: () => context.push('/graduate/recruits/${row.id}'),
            ),
        ]);
      },
    );
  }
}

/// 1학년이 챙길 일. 누르면 신입생 꿀팁의 그 자리를 연다.
class FreshmanList extends StatelessWidget {
  const FreshmanList({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _MoreRows([
        for (final tip in homeFreshmanTips)
          _TextRow(
            title: tip.title,
            detail: tip.text,
            onTap: () => context.push('/freshman', extra: tip),
          ),
      ]),
      Center(
        child: AppLinkButton(label: '신입생 꿀팁 모두 보기', arrow: true, onPressed: () => context.push('/freshman')),
      ),
    ],
  );
}

/// 3줄을 먼저 보이고 나머지는 펼친다.
class _MoreRows extends StatefulWidget {
  const _MoreRows(this.rows);

  final List<Widget> rows;

  @override
  State<_MoreRows> createState() => _MoreRowsState();
}

class _MoreRowsState extends State<_MoreRows> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final rows = widget.rows;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ..._all ? rows : rows.take(_first),
        if (!_all && rows.length > _first)
          AppButton(
            label: '${rows.length - _first}개 더 보기',
            neutral: true,
            onPressed: () => setState(() => _all = true),
          ),
      ],
    );
  }
}

class _TextRow extends StatelessWidget {
  const _TextRow({required this.title, required this.detail, required this.onTap, this.accent});

  final String title;
  final String detail;
  final String? accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s2,
          children: [
            Text(keepWords(title), style: textTheme.bodyLarge),
            Text(keepWords(detail), style: textTheme.bodyMedium),
            if (accent case final accent?)
              Text(
                accent,
                style: textTheme.bodyMedium?.copyWith(color: context.colors.fgBrand, fontWeight: AppFont.bold),
              ),
          ],
        ),
      ),
    );
  }
}
