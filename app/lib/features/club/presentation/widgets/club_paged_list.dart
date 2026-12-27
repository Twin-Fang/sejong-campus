import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../core/widgets/write_scaffold.dart';
import '../../../review/domain/entities/course_review.dart' show Paged;

/// 공지, 행사, 투표를 쪽마다 이어 받는 목록. [what]은 "공지를"처럼 적는다. 다른 목록으로 바꾸면 key를 바꾼다.
class ClubPagedList<T> extends ConsumerStatefulWidget {
  const ClubPagedList({super.key, required this.page, required this.what, required this.empty, required this.row});

  final FutureProvider<Paged<T>> Function(int page) page;
  final String what;
  final String empty;
  final Widget Function(T item) row;

  @override
  ConsumerState<ClubPagedList<T>> createState() => _ClubPagedListState<T>();
}

class _ClubPagedListState<T> extends ConsumerState<ClubPagedList<T>> {
  int _pages = 1;

  /// 받은 쪽을 모두 다시 받는다. 까닭은 화면이 보여 준다.
  Future<void> _refresh() async {
    for (var page = 0; page < _pages; page++) {
      ref.invalidate(widget.page(page));
    }
    await ref.read(widget.page(0).future).then((_) {}, onError: (_) {});
  }

  @override
  Widget build(BuildContext context) {
    final pages = [for (var page = 0; page < _pages; page++) ref.watch(widget.page(page))];
    final last = pages.last;
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        // 쓰기 버튼이 목록의 끝을 가리지 않게 비운다
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, writeButtonSpace),
        children: [
          for (final page in pages) ...[for (final item in page.value?.items ?? const []) widget.row(item as T)],
          if (last.hasError && !last.isLoading)
            SectionFailed(
              '${widget.what} 불러오지 못했어요. ${errorMessageOf(last.error!)}',
              onRetry: () => ref.invalidate(widget.page(_pages - 1)),
            )
          else if (last.value case final page?) ...[
            if (_pages == 1 && page.items.isEmpty)
              Text(keepWords(widget.empty), style: Theme.of(context).textTheme.bodyLarge),
            if (_pages < page.totalPages)
              Padding(
                padding: const EdgeInsets.only(top: AppSpace.s12),
                child: AppButton(label: '더 보기', neutral: true, onPressed: () => setState(() => _pages++)),
              ),
          ] else
            for (var i = 0; i < 3; i++) const SkeletonRow(lines: [.6, .8]),
        ],
      ),
    );
  }
}
