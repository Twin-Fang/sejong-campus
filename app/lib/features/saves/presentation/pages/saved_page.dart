import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../notice/domain/entities/notice.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../../notice/presentation/widgets/category_icon.dart';
import '../../domain/entities/save_groups.dart';
import '../providers/saves_provider.dart';
import '../widgets/save_button.dart';

class SavedPage extends ConsumerWidget {
  const SavedPage({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(savesProvider);
    // 실패는 화면이 알린다
    await ref.read(savesProvider.future).then<void>((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(savesProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => MessageView(
            message: '저장한 공지를 불러오지 못했어요\n${errorMessageOf(error)}',
            actionLabel: '다시 시도하기',
            onAction: () => ref.invalidate(savesProvider),
          ),
          data: (rows) => rows.isEmpty
              ? MessageView(
                  message: '마음에 드는 공지를 저장해 보세요\n답이나 지도에서 책갈피를 누르면 여기에 모여요.',
                  actionLabel: '질문하러 가기',
                  onAction: () => context.go('/'),
                )
              : RefreshIndicator(
                  onRefresh: () => _refresh(ref),
                  child: _SavedList(rows: rows),
                ),
        );
  }
}

class _SavedList extends StatelessWidget {
  const _SavedList({required this.rows});

  final List<Notice> rows;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final (:soon, :categories, :past) = groupSaves(rows, DateTime.now());
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Text('저장한 공지', style: textTheme.headlineMedium),
        ),
        if (soon.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
            child: Text('곧 마감해요', style: textTheme.titleLarge),
          ),
          for (final notice in soon) _SavedRow(notice: notice, tail: notice.category.label),
        ],
        for (final MapEntry(key: category, value: list) in categories.entries)
          _Group(
            title: category.label,
            count: list.length,
            leading: LineIcon(category.iconPath),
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
  const _Group({required this.title, required this.count, required this.children, this.leading});

  final String title;
  final int count;
  final Widget? leading;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return ExpansionTile(
      key: PageStorageKey(title),
      leading: leading,
      title: Text('$title $count건', style: textTheme.bodyLarge),
      shape: const Border(),
      collapsedShape: const Border(),
      tilePadding: const EdgeInsets.symmetric(horizontal: 20),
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
        padding: const EdgeInsets.fromLTRB(20, 10, 8, 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    notice.title,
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
