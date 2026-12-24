import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/appear.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../home/presentation/widgets/open_section.dart';
import '../../../home/presentation/widgets/upcoming_section.dart';
import '../../domain/entities/notice.dart';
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
  const NoticeListPage({super.key, this.category});

  /// 처음에 골라 둘 분야. 없으면 전체다.
  final NoticeCategory? category;

  @override
  ConsumerState<NoticeListPage> createState() => _NoticeListPageState();
}

class _NoticeListPageState extends ConsumerState<NoticeListPage> {
  late NoticeCategory? _category = widget.category;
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
      body: Column(
        children: [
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
            AsyncValue(value: final items?) => Appear(
              key: ValueKey(_category),
              child: AppRefreshView(
                onRefresh: _refresh,
                slivers: [_NoticeList(notices: items)],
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
                LineIcon(selected?.iconPath ?? allCategoriesPath, color: colors.fgBrand),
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
  const _NoticeList({required this.notices});

  final List<Notice> notices;

  @override
  Widget build(BuildContext context) {
    if (notices.isEmpty) {
      return const SliverFillRemaining(
        child: MessageView(scene: SolidScene.gone, message: '새 공지가 올라오면 여기에 보여 드릴게요.'),
      );
    }
    return SliverList.separated(
      itemCount: notices.length,
      separatorBuilder: (_, _) => const Divider(indent: 20, endIndent: 20),
      itemBuilder: (_, index) => NoticeTile(notice: notices[index]),
    );
  }
}
