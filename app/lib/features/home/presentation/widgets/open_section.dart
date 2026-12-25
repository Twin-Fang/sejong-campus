import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../notice/domain/entities/notice.dart';
import '../../../notice/domain/entities/notice_category.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../../notice/presentation/widgets/category_sheet.dart';
import '../../../notice/presentation/widgets/loadable.dart';
import '../providers/home_data_providers.dart';
import 'home_section.dart';

/// 지금 신청할 수 있어요: 마감이 가까운 3건을 먼저 보이고 나머지는 펼친다.
class OpenSection extends ConsumerStatefulWidget {
  const OpenSection({super.key, this.showsAllLink = true});

  /// 공지 화면 안에서는 그 화면으로 가는 글을 뺀다.
  final bool showsAllLink;

  @override
  ConsumerState<OpenSection> createState() => _OpenSectionState();
}

class _OpenSectionState extends ConsumerState<OpenSection> {
  bool _loading = false;
  bool _all = false;
  // 앞서 누른 것의 응답은 버튼을 되살리거나 실패를 알리지 않는다
  int _turn = 0;

  Future<void> _load(NoticeCategory? category, {bool more = false}) async {
    final turn = ++_turn;
    setState(() => _loading = true);
    try {
      await ref.read(openListProvider.notifier).load(category, more: more);
    } catch (error) {
      if (mounted && turn == _turn) showErrorNotice(context, errorMessageOf(error));
    }
    if (mounted && turn == _turn) setState(() => _loading = false);
  }

  Future<void> _pick(OpenList list) async {
    final picked = await showAppBottomSheet<(NoticeCategory?,)>(
      context,
      builder: (_) => CategorySheet(
        selected: list.category,
        categories: [
          for (final category in NoticeCategory.values)
            if ((list.counts[category] ?? 0) > 0) category,
        ],
      ),
    );
    if (picked == null || !mounted) return;
    setState(() => _all = false);
    await _load(picked.$1);
  }

  Future<void> _more(OpenList list) async {
    setState(() => _all = true);
    if (list.page.rows.length < list.page.total) await _load(list.category, more: true);
  }

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(openListProvider);
    return HomeSection(
      title: '지금 신청할 수 있어요',
      action: switch (list.value) {
        final value? when value.counts.isNotEmpty => _CategoryButton(
          selected: value.category,
          onTap: _loading ? null : () => _pick(value),
        ),
        _ => null,
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Loadable(value: list, onRetry: () => ref.invalidate(openListProvider), builder: (data) => _rows(data)),
          if (widget.showsAllLink)
            Center(
              child: AppLinkButton(label: '공지 모두 보기', arrow: true, onPressed: () => context.push('/notices')),
            ),
        ],
      ),
    );
  }

  Widget _rows(OpenList data) {
    final rows = [
      for (final notice in data.page.rows)
        if (!isClosedToday(notice)) notice,
    ];
    final shown = _all ? rows : rows.take(_first).toList();
    final left = data.page.total - (data.page.rows.length - rows.length) - shown.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (shown.isEmpty && left <= 0) const SectionNote('새 공지가 올라오면 여기에 보여 드릴게요.'),
        for (final notice in shown) OpenNoticeRow(notice),
        if (left > 0) AppButton(label: '$left개 더 보기', neutral: true, onPressed: _loading ? null : () => _more(data)),
      ],
    );
  }
}

// 먼저 보이는 건수
const _first = 3;
const _downPath = 'M6 9l6 6 6-6';

bool _today(Notice notice) => notice.applyEnd != null && daysLeft(notice.applyEnd!) == 0;

/// 오늘 닫힌 공지. 서버의 목록은 날짜로만 걸러서 시각이 지난 것도 온다.
bool isClosedToday(Notice notice) =>
    _today(notice) && notice.applyEndTime != null && closesIn(notice.applyEndTime).isEmpty;

/// 지금 신청할 수 있는 공지 한 줄: 남은 날, 제목, 올라온 곳.
class OpenNoticeRow extends StatelessWidget {
  const OpenNoticeRow(this.notice, {super.key, this.trailing});

  final Notice notice;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final end = notice.applyEnd;
    final large = usesLargeText(context);
    return HomeRow(
      notice: notice,
      onTap: () => context.push('/notices/${notice.id}'),
      trailing: trailing,
      children: [
        Text(
          _today(notice) && notice.applyEndTime != null ? '오늘 ${notice.applyEndTime}까지' : leftLabel(end),
          style: textTheme.bodyMedium?.copyWith(
            fontWeight: AppFont.bold,
            color: end != null && daysLeft(end) <= 3 ? context.colors.fgBrand : null,
          ),
        ),
        Text(
          keepWords(notice.title),
          maxLines: large ? null : 2,
          overflow: large ? null : TextOverflow.ellipsis,
          style: textTheme.bodyLarge,
        ),
        Text(notice.source, style: textTheme.bodyMedium),
      ],
    );
  }
}

/// 지금 보는 분야. 누르면 분야를 고르는 판이 열린다.
class _CategoryButton extends StatelessWidget {
  const _CategoryButton({required this.selected, required this.onTap});

  final NoticeCategory? selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.fgNeutral;
    return Semantics(
      hint: '분야 바꾸기',
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(foregroundColor: color, padding: EdgeInsets.zero),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpace.s2,
          children: [
            Flexible(
              child: Text(
                selected?.label ?? '전체 분야',
                style: const TextStyle(fontSize: AppFont.s15, fontWeight: AppFont.semibold),
              ),
            ),
            LineIcon(_downPath, size: AppSpace.s16, color: color),
          ],
        ),
      ),
    );
  }
}
