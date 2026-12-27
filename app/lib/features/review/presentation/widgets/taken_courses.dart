import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/write_scaffold.dart' show penPath;
import '../../../home/presentation/widgets/home_section.dart' show usesLargeText;
import '../../../notice/presentation/widgets/loadable.dart';
import '../../domain/entities/course_review.dart';
import '../providers/review_data_providers.dart';
import '../review_location.dart';
import 'more_button.dart';
import 'review_style.dart';

const _bookPath = 'M12 7C10 5.4 7.3 5 4 5v13c3.3 0 6 .4 8 2 2-1.6 4.7-2 8-2V5c-3.3 0-6 .4-8 2ZM12 7v13';

/// 처음에 보이는 과목 수.
const _few = 6;

/// 들은 과목. 쓰지 않은 과목을 누르면 쓰기로, 쓴 과목을 누르면 그 강의의 강의평으로 간다.
class TakenCourses extends ConsumerStatefulWidget {
  const TakenCourses({super.key});

  @override
  ConsumerState<TakenCourses> createState() => _TakenCoursesState();
}

class _TakenCoursesState extends ConsumerState<TakenCourses> {
  bool _all = false;

  void _open(WritableCourse course) {
    final mine = ref.read(myReviewsProvider).value ?? const [];
    final written = mine.where((it) => it.courseNumber == course.courseNumber).firstOrNull;
    context.push(
      written == null
          ? reviewWriteLocation(course.courseNumber)
          : courseReviewsLocation(written.courseNumber, written.instructor),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const ReviewHeading('내 강의'),
      const SizedBox(height: AppSpace.s12),
      Loadable(
        value: ref.watch(writableCoursesProvider),
        onRetry: () => ref.invalidate(writableCoursesProvider),
        errorText: '들은 과목을 불러오지 못했어요.',
        builder: _courses,
      ),
    ],
  );

  Widget _courses(WritableCourses found) {
    if (!found.received) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: reviewInset),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s12,
          children: [
            Text(
              keepWords('학교에서 성적과 시간표를 받으면 들은 과목에 강의평을 쓸 수 있어요.'),
              style: reviewText(context, color: context.colors.fgMuted),
            ),
            AppButton(label: '성적과 시간표 받기', neutral: true, onPressed: () => context.go('/me')),
          ],
        ),
      );
    }
    if (found.courses.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: reviewInset),
        child: Text('수업을 들으면 여기에서 고를 수 있어요.', style: reviewText(context, color: context.colors.fgMuted)),
      );
    }
    final next = found.courses.where((it) => !it.reviewed).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final course in found.courses.take(_all ? found.courses.length : _few))
          _CourseRow(course, onTap: () => _open(course)),
        if (!_all && found.courses.length > _few)
          MoreButton(label: '내 강의 더 보기', onMore: () async => setState(() => _all = true)),
        if (next != null) ...[const SizedBox(height: AppSpace.s12), _Ask(next, onTap: () => _open(next))],
      ],
    );
  }
}

/// 그림이 놓이는 동그라미.
class _Badge extends StatelessWidget {
  const _Badge(this.path, {required this.size, required this.background, required this.color});

  final String path;
  final double size;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: background, shape: BoxShape.circle),
    child: LineIcon(path, size: size / 2, color: color),
  );
}

class _CourseRow extends StatelessWidget {
  const _CourseRow(this.course, {required this.onTap});

  final WritableCourse course;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // 글자가 크면 과목 이름이 좁아져 오른쪽에 붙는 것을 아래로 내린다
    final isLarge = usesLargeText(context);
    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8),
      decoration: BoxDecoration(color: colors.bgNeutralWeak, borderRadius: BorderRadius.circular(6)),
      child: Text(
        course.reviewed ? '이미 썼어요' : '강의평 쓰기',
        style: reviewText(context, size: AppFont.s12, line: 24, color: colors.fgMuted),
      ),
    );
    return MergeSemantics(
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: reviewInset, vertical: AppSpace.s6),
          child: Row(
            spacing: AppSpace.s8,
            children: [
              _Badge(_bookPath, size: 40, background: colors.bgNeutralWeak, color: colors.fgMuted),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(keepWords(course.name), style: reviewText(context, size: AppFont.s15, bold: true)),
                    Text(course.termName, style: reviewText(context, color: colors.fgSubtle)),
                    if (isLarge) badge,
                  ],
                ),
              ),
              if (!isLarge) badge,
            ],
          ),
        ),
      ),
    );
  }
}

/// 아직 쓰지 않은 과목 하나를 집어 쓰기를 권한다.
class _Ask extends StatelessWidget {
  const _Ask(this.course, {required this.onTap});

  final WritableCourse course;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return MergeSemantics(
      child: Material(
        color: colors.bgNeutralWeak,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.s24),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s16,
              children: [
                _Badge(penPath, size: 48, background: colors.bgDefault, color: colors.fgBrand),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text.rich(
                        TextSpan(
                          text: '${course.termName}에 들은\n',
                          children: [
                            TextSpan(
                              text: keepWords(course.name),
                              style: TextStyle(fontWeight: AppFont.bold, color: colors.fgNeutral),
                            ),
                            TextSpan(text: keepWords(' 수업은 어땠어요?\n다른 학생에게 알려 주세요.')),
                          ],
                        ),
                        style: reviewText(context, color: colors.fgMuted),
                      ),
                      const SizedBox(height: AppSpace.s10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10),
                        decoration: BoxDecoration(color: colors.bgDefault, borderRadius: BorderRadius.circular(8)),
                        child: Text(
                          '강의평 쓰기',
                          style: reviewText(context, size: AppFont.s12, line: 30, color: colors.fgBrand, bold: true),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
