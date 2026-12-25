import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/freshman_tip.dart';
import '../widgets/outside_link.dart';

/// 신입생 안내: 시기별 할 일과 주제별 팁. [opened]가 있으면 그 팁이 보이는 자리에서 연다.
class FreshmanPage extends StatelessWidget {
  const FreshmanPage({super.key, this.opened});

  final FreshmanTip? opened;

  @override
  Widget build(BuildContext context) => BackScaffold(
    title: '신입생 꿀팁',
    body: SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: AppSpace.s32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, 0),
            child: MutedText(
              '세종대 누리집에서 ${pastDateLabel(freshmanCheckedOn)}에 확인한 내용이에요. 학과와 입학 연도에 따라 다를 수 있으니 원문을 함께 확인해 주세요.',
            ),
          ),
          _Tips('시기별 할 일', freshmanStages, opened: opened),
          const SectionGap(),
          _Tips('주제별 팁', freshmanTopics, opened: opened),
        ],
      ),
    ),
  );
}

/// 한 번에 한 묶음만 보인다.
class _Tips extends StatefulWidget {
  const _Tips(this.title, this.groups, {required this.opened});

  final String title;
  final List<TipGroup> groups;
  final FreshmanTip? opened;

  @override
  State<_Tips> createState() => _TipsState();
}

class _TipsState extends State<_Tips> {
  late TipGroup _picked = widget.groups.firstWhere(
    (group) => group.tips.contains(widget.opened),
    orElse: () => widget.groups.first,
  );
  final _openedKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final opened = _openedKey.currentContext;
      if (opened != null) Scrollable.ensureVisible(opened);
    });
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpace.s20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(widget.title, style: Theme.of(context).textTheme.titleLarge)),
        const SizedBox(height: AppSpace.s12),
        Wrap(
          spacing: AppSpace.s8,
          runSpacing: AppSpace.s8,
          children: [
            for (final group in widget.groups)
              AppChip(label: group.name, selected: group == _picked, onTap: () => setState(() => _picked = group)),
          ],
        ),
        for (final tip in _picked.tips) ...[
          _TipTile(tip, key: tip == widget.opened ? _openedKey : null),
          const Divider(),
        ],
      ],
    ),
  );
}

class _TipTile extends StatelessWidget {
  const _TipTile(this.tip, {super.key});

  final FreshmanTip tip;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s16, bottom: AppSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.s4,
        children: [
          Text(keepWords(tip.title), style: textTheme.titleLarge),
          Text(keepWords(tip.text), style: textTheme.bodyLarge),
          Wrap(
            spacing: AppSpace.s16,
            children: [
              if (tip.to case final to?)
                AppLinkButton(
                  label: to.label,
                  arrow: true,
                  onPressed: () => context.push(to.path, extra: to.category),
                ),
              OutsideLink(label: '원문 보기', url: tip.source),
            ],
          ),
        ],
      ),
    );
  }
}
