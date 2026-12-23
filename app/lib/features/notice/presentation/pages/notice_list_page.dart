import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/appear.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../../core/widgets/notice_snack_bar.dart';
import '../../domain/entities/notice.dart';
import '../../domain/entities/notice_category.dart';
import '../providers/notice_list_provider.dart';
import '../widgets/notice_tile.dart';

class NoticeListPage extends ConsumerStatefulWidget {
  const NoticeListPage({super.key, this.category});

  /// 처음에 골라 둘 분야. 없으면 전체다.
  final NoticeCategory? category;

  @override
  ConsumerState<NoticeListPage> createState() => _NoticeListPageState();
}

class _NoticeListPageState extends ConsumerState<NoticeListPage> {
  late NoticeCategory? _category = widget.category;

  Future<void> _refresh() async {
    try {
      ref.invalidate(noticeListProvider(_category));
      await ref.read(noticeListProvider(_category).future);
    } catch (error) {
      // 보던 목록은 그대로 두고 실패만 알린다
      if (!mounted) return;
      showNotice(context, errorMessageOf(error));
    }
  }

  @override
  Widget build(BuildContext context) {
    final notices = ref.watch(noticeListProvider(_category));
    return BackScaffold(
      title: '공지',
      body: Column(
        children: [
          _CategoryChips(selected: _category, onSelect: (category) => setState(() => _category = category)),
          Expanded(
            child: switch (notices) {
              AsyncValue(value: final items?) => RefreshIndicator(
                onRefresh: _refresh,
                child: Appear(
                  key: ValueKey(_category),
                  child: _NoticeList(notices: items),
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
      ),
    );
  }
}

class _CategoryChips extends StatelessWidget {
  const _CategoryChips({required this.selected, required this.onSelect});

  final NoticeCategory? selected;
  final ValueChanged<NoticeCategory?> onSelect;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s8),
      child: Row(
        spacing: AppSpace.s8,
        children: [
          for (final category in [null, ...NoticeCategory.values])
            AppChip(label: category?.label ?? '전체', selected: category == selected, onTap: () => onSelect(category)),
        ],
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
      // 비어 있어도 당겨서 새로 고칠 수 있게 스크롤 안에 둔다
      return const CustomScrollView(
        physics: AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverFillRemaining(
            child: MessageView(scene: SolidScene.gone, message: '새 공지가 올라오면 여기에 보여 드릴게요.'),
          ),
        ],
      );
    }
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: notices.length,
      separatorBuilder: (_, _) => const Divider(indent: 20, endIndent: 20),
      itemBuilder: (_, index) => NoticeTile(notice: notices[index]),
    );
  }
}
