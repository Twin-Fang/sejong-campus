import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/appear.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../home/presentation/widgets/open_section.dart';
import '../../../home/presentation/widgets/upcoming_section.dart';
import '../../../student_news/presentation/widgets/student_news_list.dart';
import '../../domain/entities/notice_category.dart';
import '../providers/notice_list_provider.dart';
import '../widgets/category_icon.dart';
import '../widgets/category_sheet.dart';
import '../widgets/notice_tile.dart';

const _openPath = 'M6 9l6 6 6-6';

enum _NoticeTab {
  all('전체'),
  open('신청 중'),
  upcoming('곧 올라와요');

  const _NoticeTab(this.label);

  final String label;
}

class NoticeListPage extends ConsumerStatefulWidget {
  const NoticeListPage({super.key, this.category, this.isStudent = false});

  /// 처음에 골라 둘 분야. 없으면 전체다.
  final NoticeCategory? category;

  /// 학생 소식을 먼저 보일지.
  final bool isStudent;

  @override
  ConsumerState<NoticeListPage> createState() => _NoticeListPageState();
}

class _NoticeListPageState extends ConsumerState<NoticeListPage> {
  late NoticeCategory? _category = widget.category;
  late bool _isStudent = widget.isStudent;
  _NoticeTab _tab = _NoticeTab.all;

  Future<void> _refresh() async {
    try {
      ref.invalidate(noticeListProvider(_category));
      await ref.read(noticeListProvider(_category).future);
    } catch (error) {
      // 보던 목록은 그대로 두고 실패만 알린다
      if (!mounted) return;
      showErrorNotice(context, errorMessageOf(error));
    }
  }

  Future<void> _pickCategory() async {
    final picked = await showAppBottomSheet<(NoticeCategory?,)>(
      context,
      builder: (_) => CategorySheet(selected: _category),
    );
    if (picked != null && mounted) setState(() => _category = picked.$1);
  }

  @override
  Widget build(BuildContext context) {
    return BackScaffold(
      title: '공지',
      actions: [
        if (_isStudent && ref.watch(sessionTokenProvider) != null)
          Padding(
            padding: const EdgeInsets.only(right: AppSpace.s20),
            child: AppLinkButton(label: '내가 올린 소식', arrow: true, onPressed: () => context.push('/student-news/mine')),
          ),
      ],
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s4, AppSpace.s20, 0),
            child: _SideSwitch(isStudent: _isStudent, onSelect: (value) => setState(() => _isStudent = value)),
          ),
          if (_isStudent)
            const Expanded(child: StudentNewsList())
          else ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
              child: AppLineTabs(
                options: [for (final tab in _NoticeTab.values) (tab, tab.label)],
                selected: _tab,
                onSelect: (tab) => setState(() => _tab = tab),
              ),
            ),
            Expanded(
              child: switch (_tab) {
                _NoticeTab.all => _allNotices(),
                _NoticeTab.open => const SingleChildScrollView(child: OpenSection(showsAllLink: false)),
                _NoticeTab.upcoming => const SingleChildScrollView(child: UpcomingSection()),
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _allNotices() {
    final notices = ref.watch(noticeListProvider(_category));
    return Column(
      children: [
        _CategoryButton(selected: _category, onTap: _pickCategory),
        Expanded(
          child: switch (notices) {
            AsyncValue(value: final feed?) => Appear(
              key: ValueKey(_category),
              child: AppRefreshView(
                onRefresh: _refresh,
                slivers: [_NoticeList(feed: feed, category: _category)],
              ),
            ),
            AsyncValue(isLoading: true) => const SkeletonList(),
            AsyncValue(:final error?) => MessageView.error(
              error,
              onRetry: () => ref.invalidate(noticeListProvider(_category)),
            ),
            _ => const SizedBox.shrink(),
          },
        ),
      ],
    );
  }
}

/// 학교 공지와 학생 소식 가운데 하나를 고른다. 서로 다른 곳에서 온 글이라 아래의 탭보다 크게 나눈다.
class _SideSwitch extends StatelessWidget {
  const _SideSwitch({required this.isStudent, required this.onSelect});

  final bool isStudent;
  final ValueChanged<bool> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors, style = Theme.of(context).textTheme.labelLarge;
    return Container(
      padding: const EdgeInsets.all(AppSpace.s4),
      decoration: BoxDecoration(color: colors.bgNeutralWeak, borderRadius: BorderRadius.circular(AppRadius.r3)),
      child: Row(
        children: [
          for (final (value, label) in const [(false, '학교 공지'), (true, '학생 소식')])
            Expanded(
              child: Semantics(
                button: true,
                selected: value == isStudent,
                child: Material(
                  color: value == isStudent ? colors.bgDefault : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.r2),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: value == isStudent
                        ? null
                        : () {
                            AppHaptics.select();
                            onSelect(value);
                          },
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Center(
                        child: Text(
                          label,
                          style: style?.copyWith(color: value == isStudent ? colors.fgNeutral : colors.fgMuted),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 지금 보는 분야. 누르면 모든 분야를 펼친다.
class _CategoryButton extends StatelessWidget {
  const _CategoryButton({required this.selected, required this.onTap});

  final NoticeCategory? selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        button: true,
        hint: '분야 바꾸기',
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.r3),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpace.s8,
              children: [
                if (selected != null) CategoryIcon(selected!) else LineIcon(allCategoriesPath, color: colors.fgBrand),
                Flexible(child: Text(selected?.label ?? '전체 공지', style: Theme.of(context).textTheme.titleLarge)),
                LineIcon(_openPath, size: AppSpace.s20, color: colors.fgSubtle),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NoticeList extends StatelessWidget {
  const _NoticeList({required this.feed, required this.category});

  final NoticeFeed feed;
  final NoticeCategory? category;

  @override
  Widget build(BuildContext context) {
    final notices = feed.items;
    if (notices.isEmpty) {
      return const SliverFillRemaining(
        child: MessageView(scene: SolidScene.gone, message: '새 공지가 올라오면 여기에 보여 드릴게요.'),
      );
    }
    return SliverList.separated(
      itemCount: notices.length + 1,
      separatorBuilder: (_, _) => const Divider(indent: 20, endIndent: 20),
      itemBuilder: (_, index) => index < notices.length
          ? NoticeTile(notice: notices[index])
          // 쪽마다 새로 만들어 목록의 끝이 보일 때마다 다음 쪽을 받는다
          : _ListEnd(key: ValueKey(feed.nextPage), feed: feed, category: category),
    );
  }
}

/// 목록의 끝. 남은 공지가 있으면 보일 때 이어 받고, 받지 못하면 다시 시도할 수 있다.
class _ListEnd extends ConsumerStatefulWidget {
  const _ListEnd({super.key, required this.feed, required this.category});

  final NoticeFeed feed;
  final NoticeCategory? category;

  @override
  ConsumerState<_ListEnd> createState() => _ListEndState();
}

class _ListEndState extends ConsumerState<_ListEnd> {
  Object? _error;

  @override
  void initState() {
    super.initState();
    if (widget.feed.nextPage != null) _load();
  }

  Future<void> _load() async {
    try {
      await ref.read(noticeListProvider(widget.category).notifier).loadMore();
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  void _retry() {
    setState(() => _error = null);
    _load();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
    child: switch ((widget.feed.nextPage, _error)) {
      (null, _) => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s24),
        child: Text('공지를 모두 봤어요', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
      ),
      (_, final error?) => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s16),
        child: SectionFailed('공지를 더 불러오지 못했어요. ${errorMessageOf(error)}', onRetry: _retry),
      ),
      _ => Semantics(label: '공지를 더 불러오고 있어요', child: const SkeletonRow()),
    },
  );
}
