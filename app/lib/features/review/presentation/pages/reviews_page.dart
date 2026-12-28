import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../notice/presentation/widgets/loadable.dart';
import '../../domain/entities/course_review.dart';
import '../providers/review_data_providers.dart';
import '../review_location.dart';
import '../widgets/more_button.dart';
import '../widgets/recent_review_row.dart';
import '../widgets/review_item.dart';
import '../widgets/review_style.dart';
import '../widgets/stars.dart';
import '../widgets/taken_courses.dart';

const _searchPath = 'M10.5 4a6.5 6.5 0 1 0 0 13a6.5 6.5 0 1 0 0-13M15.5 15.5 20 20';
const _clearPath = 'M6 6l12 12M18 6 6 18';

/// 강의평. 찾기, 내 강의, 최근 강의평, 내가 쓴 강의평 순서다. 찾는 동안에는 찾은 강의만 보인다.
class ReviewsPage extends ConsumerStatefulWidget {
  const ReviewsPage({super.key});

  @override
  ConsumerState<ReviewsPage> createState() => _ReviewsPageState();
}

class _ReviewsPageState extends ConsumerState<ReviewsPage> {
  final _typed = TextEditingController();
  String _query = '';
  Timer? _typing;

  @override
  void dispose() {
    _typing?.cancel();
    _typed.dispose();
    super.dispose();
  }

  // 다 적을 때까지 잠깐 기다렸다가 찾는다
  void _onTyped(String value) {
    _typing?.cancel();
    _typing = Timer(AppMotion.normal, () => setState(() => _query = value.trim()));
  }

  void _clear() {
    _typing?.cancel();
    _typed.clear();
    setState(() => _query = '');
  }

  Future<void> _refresh() async {
    try {
      if (_query.isNotEmpty) {
        ref.invalidate(reviewedCoursesProvider(_query));
        await ref.read(reviewedCoursesProvider(_query).future);
        return;
      }
      ref.invalidate(writableCoursesProvider);
      ref.invalidate(myReviewsProvider);
      ref.invalidate(recentReviewsProvider);
      await ref.read(recentReviewsProvider.future);
    } catch (error) {
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
  }

  @override
  Widget build(BuildContext context) => BackScaffold(
    title: '강의평',
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: reviewEdge),
          child: _SearchField(controller: _typed, onChanged: _onTyped, onClear: _clear),
        ),
        Expanded(
          child: AppRefreshView.list(
            // 찾기 시작하거나 그만두면 맨 위부터 보인다
            key: ValueKey(_query.isEmpty),
            onRefresh: _refresh,
            padding: const EdgeInsets.fromLTRB(reviewEdge, 0, reviewEdge, AppSpace.s40),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: _query.isEmpty ? _home() : [_found()],
          ),
        ),
      ],
    ),
  );

  /// 내 강의, 최근 강의평, 내가 쓴 강의평 순서다.
  List<Widget> _home() {
    final mine = ref.watch(myReviewsProvider);
    return [
      const TakenCourses(),
      const SizedBox(height: AppSpace.s12),
      AppButton(label: '학교 강의평가 이어서 하기', neutral: true, onPressed: () => context.push('/reviews/evaluation')),
      const ReviewHeading('최근 강의평'),
      Loadable(
        value: ref.watch(recentReviewsProvider),
        onRetry: () => ref.invalidate(recentReviewsProvider),
        errorText: '최근 강의평을 불러오지 못했어요.',
        builder: _recent,
      ),
      // 내가 쓴 글이 있거나 불러오지 못했을 때만 보인다
      if (mine.value?.isNotEmpty ?? mine.hasError) ...[
        const ReviewHeading('내가 쓴 강의평'),
        Loadable(
          value: mine,
          onRetry: () => ref.invalidate(myReviewsProvider),
          errorText: '내가 쓴 강의평을 불러오지 못했어요.',
          builder: (reviews) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final review in reviews) ReviewItem(key: ValueKey(review.id), review: review, showCourse: true),
            ],
          ),
        ),
      ],
    ];
  }

  Widget _recent(Paged<CourseReview> found) {
    if (found.items.isEmpty) return const _Note('들은 수업의 첫 강의평을 남겨 보세요.');
    // 보는 동안 새 글이 올라오면 앞의 글이 다음 쪽에 한 번 더 온다
    final reviews = {for (final it in found.items) it.id: it}.values;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final review in reviews) RecentReviewRow(review, key: ValueKey(review.id)),
        if (found.hasMore)
          MoreButton(label: '강의평 더 보기', onMore: () => ref.read(recentReviewsProvider.notifier).loadMore()),
      ],
    );
  }

  Widget _found() => Loadable(
    key: ValueKey(_query),
    value: ref.watch(reviewedCoursesProvider(_query)),
    onRetry: () => ref.invalidate(reviewedCoursesProvider(_query)),
    loading: const Padding(
      padding: EdgeInsets.symmetric(horizontal: reviewInset),
      child: Column(children: [SkeletonRow(trailing: 96), SkeletonRow(trailing: 96), SkeletonRow(trailing: 96)]),
    ),
    builder: (found) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: _Note(found.total > 0 ? '강의 ${found.total}개' : '맞는 강의평을 찾지 못했어요. 다른 말로 찾아보세요.'),
        ),
        for (final (index, course) in found.items.indexed) ...[if (index > 0) const Divider(), _CourseRow(course)],
        if (found.hasMore)
          MoreButton(label: '강의 더 보기', onMore: () => ref.read(reviewedCoursesProvider(_query).notifier).loadMore()),
      ],
    ),
  );
}

/// 목록 위의 짧은 안내.
class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(reviewInset, AppSpace.s14, reviewInset, 0),
    child: Text(keepWords(text), style: Theme.of(context).textTheme.bodyMedium),
  );
}

/// 맨 위에 고정된 찾기 칸. 적기 시작하면 돋보기가 지우기로 바뀐다.
class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onChanged, required this.onClear});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none);
    return Semantics(
      label: '강의 찾기',
      child: TextField(
        controller: controller,
        autocorrect: false,
        textInputAction: TextInputAction.search,
        onChanged: onChanged,
        style: reviewText(context, size: AppFont.s15),
        decoration: InputDecoration(
          hintText: '과목이나 교수 이름',
          hintStyle: reviewText(context, size: AppFont.s15, color: colors.fgSubtle),
          filled: true,
          fillColor: colors.bgNeutralWeak,
          constraints: const BoxConstraints(minHeight: 48),
          contentPadding: const EdgeInsets.fromLTRB(AppSpace.s16, AppSpace.s14, 0, AppSpace.s14),
          enabledBorder: border,
          focusedBorder: border.copyWith(borderSide: BorderSide(color: colors.fgNeutral, width: 2)),
          suffixIconConstraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          suffixIcon: ListenableBuilder(
            listenable: controller,
            builder: (_, _) => controller.text.isEmpty
                ? const Center(widthFactor: 1, heightFactor: 1, child: LineIcon(_searchPath, size: 22))
                : IconButton(
                    tooltip: '적은 것 지우기',
                    onPressed: onClear,
                    icon: LineIcon(_clearPath, size: 18, color: colors.fgMuted),
                  ),
          ),
        ),
      ),
    );
  }
}

class _CourseRow extends StatelessWidget {
  const _CourseRow(this.course);

  final ReviewedCourse course;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => context.push(courseReviewsLocation(course.courseNumber, course.instructor)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: reviewInset, vertical: AppSpace.s20),
        child: Row(
          spacing: AppSpace.s12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(course.courseName, style: textTheme.titleLarge),
                  Text('${course.instructor} 교수님 · 강의평 ${course.reviewCount}개', style: textTheme.bodyMedium),
                ],
              ),
            ),
            Stars(course.averageRating),
          ],
        ),
      ),
    );
  }
}
