import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/widgets/appear.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_snack_bar.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../notice/domain/entities/notice.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../../notice/presentation/widgets/category_icon.dart';
import '../../domain/entities/save_groups.dart';
import '../providers/saves_provider.dart';
import '../widgets/save_button.dart';

class SavedPage extends ConsumerStatefulWidget {
  const SavedPage({super.key});

  @override
  ConsumerState<SavedPage> createState() => _SavedPageState();
}

class _SavedPageState extends ConsumerState<SavedPage> {
  @override
  void initState() {
    super.initState();
    // 처음 열 때도 홈이 앞서 받아 둔 목록은 오래됐을 수 있어 다시 받는다. 지금 처음 받는 중이면 그대로 둔다
    WidgetsBinding.instance.addPostFrameCallback((_) => _refetch());
  }

  void _refetch() {
    if (mounted && !ref.read(savesProvider).isLoading) ref.invalidate(savesProvider);
  }

  Future<void> _refresh() async {
    ref.invalidate(savesProvider);
    // 실패는 화면이 알린다
    await ref.read(savesProvider.future).then<void>((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    // 다시 받지 못했어도 보던 목록은 두고 알리기만 한다
    ref.listen(savesProvider, (_, next) {
      if (next.hasError && !next.isLoading && (next.value?.isNotEmpty ?? false)) {
        showNotice(context, errorMessageOf(next.error!));
      }
    });
    final saves = ref.watch(savesProvider);
    final rows = saves.value;
    final Widget body;
    if (saves.hasError && (rows == null || rows.isEmpty)) {
      body = MessageView(
        message: '저장한 공지를 불러오지 못했어요\n${errorMessageOf(saves.error!)}',
        actionLabel: '다시 시도하기',
        onAction: () => ref.invalidate(savesProvider),
      );
    } else if (rows == null || saves.isReloading) {
      body = const SkeletonList();
    } else if (rows.isEmpty) {
      // 빈 화면도 당겨서 다시 받을 수 있게 화면 높이만큼 스크롤되게 한다
      final empty = MessageView(
        message: '마음에 드는 공지를 저장해 보세요\n답이나 지도에서 책갈피를 누르면 여기에 모여요.',
        actionLabel: '질문하러 가기',
        onAction: () => context.go('/'),
      );
      body = RefreshIndicator(
        onRefresh: _refresh,
        child: LayoutBuilder(
          builder: (_, box) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: SizedBox(height: box.maxHeight, child: empty),
          ),
        ),
      );
    } else {
      body = RefreshIndicator(
        onRefresh: _refresh,
        child: Appear(child: _SavedList(rows: rows)),
      );
    }
    return RefetchOnReturn(path: '/saved', onReturn: _refetch, child: body);
  }
}

// 저장한 공지가 이만큼까지면 묶음을 펼쳐 둔다
const _openUpTo = 5;

class _SavedList extends StatelessWidget {
  const _SavedList({required this.rows});

  final List<Notice> rows;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (:soon, :categories, :past) = groupSaves(rows, seoulNow());
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: AppSpace.s32),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s16, AppSpace.s20, AppSpace.s8),
          child: Text('저장한 공지', style: textTheme.headlineMedium),
        ),
        if (soon.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s16, AppSpace.s20, AppSpace.s4),
            child: Text('곧 마감해요', style: textTheme.titleLarge),
          ),
          for (final notice in soon) _SavedRow(notice: notice, tail: notice.category.label),
        ],
        for (final MapEntry(key: category, value: list) in categories.entries)
          _Group(
            title: category.label,
            count: list.length,
            leading: LineIcon(category.iconPath),
            isOpen: rows.length <= _openUpTo,
            children: [for (final notice in list) _SavedRow(notice: notice, tail: notice.organization)],
          ),
        if (past.isNotEmpty)
          _Group(
            title: '지난 공지',
            count: past.length,
            children: [for (final notice in past) _SavedRow(notice: notice, tail: notice.category.label)],
          ),
      ],
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.count, required this.children, this.leading, this.isOpen = false});

  final String title;
  final int count;
  final Widget? leading;
  final bool isOpen;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ExpansionTile(
      key: PageStorageKey(title),
      leading: leading,
      initiallyExpanded: isOpen,
      title: Text('$title $count건', style: textTheme.bodyLarge),
      shape: const Border(),
      collapsedShape: const Border(),
      tilePadding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
      children: children,
    );
  }
}

class _SavedRow extends StatelessWidget {
  const _SavedRow({required this.notice, required this.tail});

  final Notice notice;
  final String tail;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final off = notice.status != NoticeStatus.current;
    final state = off ? notice.status.label : dueLabel(notice.applyEnd);
    return InkWell(
      onTap: () => context.push('/notices/${notice.id}'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s10, AppSpace.s8, AppSpace.s10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.s2,
                children: [
                  Text(
                    keepWords(notice.title),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyLarge?.copyWith(color: off ? context.colors.fgSubtle : null),
                  ),
                  Text('$state · $tail', style: textTheme.bodyMedium),
                ],
              ),
            ),
            SaveButton(notice: notice),
          ],
        ),
      ),
    );
  }
}
