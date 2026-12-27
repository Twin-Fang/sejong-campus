import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../community/presentation/widgets/pending_view.dart';
import '../../../friend/presentation/friend_labels.dart' show peoplePath;
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/gathering.dart';
import '../gather_labels.dart';
import '../providers/gather_data_providers.dart';
import 'gather_rows.dart';

/// 내 활동의 같이 하기: 올린 글과 참여한 글.
class MyGatherings extends ConsumerWidget {
  const MyGatherings({super.key});

  /// 올린 글에서 지금 할 일.
  static String? _mineNote(Gathering item) =>
      item.applicantCount > 0 && !item.isFinished && !item.hasMet && !item.isFull
      ? '${item.applicantCount}명이 지원했어요. 함께할 학생을 골라 주세요'
      : null;

  /// 지원한 글이 지금 어떤지.
  static String? _joinedNote(Gathering item) => !item.isApplied
      ? null
      : item.isFinished || item.isFull
      ? '글쓴이가 다른 학생과 함께하기로 했어요'
      : '글쓴이가 고르고 있어요';

  Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    try {
      await Future.wait([ref.refresh(myGatheringsProvider.future), ref.refresh(joinedGatheringsProvider.future)]);
    } catch (error) {
      if (context.mounted) showErrorNotice(context, errorMessageOf(error));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mineAsync = ref.watch(myGatheringsProvider), joinedAsync = ref.watch(joinedGatheringsProvider);
    final mine = currentOf(mineAsync), joined = currentOf(joinedAsync);
    if (mine == null || joined == null) {
      return PendingView(
        async: mine == null && mineAsync.hasError ? mineAsync : joinedAsync,
        failed: '같이 하기의 글을 불러오지 못했어요',
        onRetry: () => ref
          ..invalidate(myGatheringsProvider)
          ..invalidate(joinedGatheringsProvider),
      );
    }
    if (mine.isEmpty && joined.isEmpty) {
      return EmptyView(
        icon: peoplePath,
        title: '같이 할 사람을 찾아보세요',
        message: '올린 글과 참여한 글을 여기에서 모아 봐요.',
        actionLabel: '같이 하기 보기',
        onAction: () => context.push(gatherPath),
      );
    }
    final parts = [
      (title: '올린 글', items: mine, noteOf: _mineNote),
      (title: '참여한 글', items: joined, noteOf: _joinedNote),
    ].where((part) => part.items.isNotEmpty);
    return RefreshIndicator(
      onRefresh: () => _refresh(context, ref),
      child: ListView(
        key: const PageStorageKey('my-gatherings'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: AppSpace.s24),
        children: [
          for (final (index, part) in parts.indexed) ...[
            if (index > 0) const SectionGap(),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s20, AppSpace.s20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(header: true, child: Text(part.title, style: Theme.of(context).textTheme.titleLarge)),
                  GatherRows(part.items, noteOf: part.noteOf),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
