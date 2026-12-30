import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/refetch_on_return.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../../router/locations.dart';
import '../../../course/presentation/widgets/course_sections.dart';
import '../../../me/domain/entities/academic.dart';
import '../../../me/domain/entities/timetable.dart';
import '../../../me/presentation/providers/current_classes_provider.dart';
import '../../../me/presentation/providers/me_data_providers.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../me/presentation/widgets/formats.dart';
import '../../../menu/domain/entities/app_feature.dart';
import '../../../menu/presentation/open_feature.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../../settings/presentation/pages/settings_page.dart';

const _tools = {
  '수강 준비': [
    (AppFeature.timetable, '강의를 골라 시간표를 만들어요'),
    (AppFeature.registration, '실제 화면처럼 미리 해 봐요'),
    (AppFeature.reviews, '먼저 들은 학생의 평가를 봐요'),
  ],
  '공부': [
    (AppFeature.studyTimer, '공부한 시간을 재고 순위를 봐요'),
    (AppFeature.exams, '시험 자료를 보고 올려요'),
    (AppFeature.quiz, '문제를 만들고 다 함께 풀어요'),
    (AppFeature.classroom, '빈 강의실과 스터디룸을 찾아 예약해요'),
    (AppFeature.readingRoom, '도서관에 빈자리가 있는지 봐요'),
  ],
};

const _side = EdgeInsets.symmetric(horizontal: AppSpace.s20);

/// 하단 탭의 수업. 오늘 수업과 내 과목이 먼저 나오고, 수업에 쓰는 기능과 졸업까지 남은 학점이 이어진다.
class StudyPage extends ConsumerWidget {
  const StudyPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loggedIn = ref.watch(sessionTokenProvider) != null;
    final result = loggedIn ? currentOf(ref.watch(academicProvider))?.result : null;
    return RefetchOnReturn(
      path: '/study',
      onReturn: () {
        ref.invalidate(academicProvider);
        ref.invalidate(mainClassesProvider);
        ref.invalidate(calendarProvider);
        refreshCourses(ref);
      },
      // 구역이 화면에서 벗어났다 돌아올 때 다시 받으면 높이가 바뀌어 화면이 튀므로 한 번에 그린다
      child: SingleChildScrollView(
        // 떠 있는 하단 메뉴가 마지막 줄을 가리지 않게 비운다
        padding: EdgeInsets.only(top: AppSpace.s8, bottom: AppSpace.s24 + MediaQuery.paddingOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (loggedIn) const _Today() else const _Guest(),
            const SizedBox(height: AppSpace.s8),
            if (loggedIn) const MyCoursesSection(),
            for (final MapEntry(key: title, value: tools) in _tools.entries) ...[
              SettingsHeading(title),
              for (final (feature, description) in tools)
                AppRow(
                  icon: feature.icon,
                  label: feature.label,
                  description: description,
                  onTap: () => openFeature(context, ref, feature),
                ),
            ],
            if (result != null) ...[
              const SizedBox(height: AppSpace.s16),
              const SectionGap(),
              const SizedBox(height: AppSpace.s8),
              AppRow(
                icon: AppFeature.graduate.icon,
                label: '성적과 졸업 요건',
                description: gradesAnswer(result),
                onTap: () => context.push('/study/grades'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Guest extends StatelessWidget {
  const _Guest();

  @override
  Widget build(BuildContext context) => _Notice(
    title: '로그인하면 오늘 수업을 볼 수 있어요',
    message: '시간과 강의실을 바로 알려 드려요.',
    label: '로그인하기',
    onPressed: () => context.push(loginLocation()),
  );
}

/// 오늘 수업. 성적과 시간표를 받지 않았거나 못 불러왔으면 그 까닭과 할 일을 보인다.
class _Today extends ConsumerWidget {
  const _Today();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(academicProvider);
    final main = ref.watch(mainClassesProvider);
    final calendar = ref.watch(calendarProvider);
    final academic = currentOf(async);
    void open() => context.push('/study/schedule');
    final classes = ref.watch(currentClassesProvider);
    bool isFailed(AsyncValue<Object?> it) => !it.hasValue && it.hasError && !it.isLoading;
    // 대표 시간표가 있으면 학교에서 받은 것을 못 읽어도 보인다
    final failed = isFailed(main) ? main : (classes == null && isFailed(async) ? async : null);
    if (failed != null) {
      return _Notice(
        title: '수업을 불러오지 못했어요',
        message: errorMessageOf(failed.error!),
        label: '다시 시도하기',
        onPressed: () {
          ref.invalidate(academicProvider);
          ref.invalidate(mainClassesProvider);
        },
      );
    }
    // 학사일정을 못 읽어도 시간표는 보인다
    if ((academic == null && classes == null) || !main.hasValue || (calendar.isLoading && !calendar.hasValue)) {
      return const Padding(
        padding: _side,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.s16,
          children: [Skeleton(width: 200, height: 70), Skeleton(height: 56), Skeleton(height: 56)],
        ),
      );
    }
    if (classes == null) {
      return _Notice(
        title: '이번 학기 수업을 여기에서 봐요',
        message: '학사정보시스템에서 시간표를 받아 오늘 수업과 강의실을 알려 드려요.',
        label: academic!.consented ? '시간표 받기' : '동의하고 받기',
        onPressed: open,
      );
    }
    final now = seoulNow();
    if (onVacation(calendar.value ?? const [], now)) {
      return _Notice(title: '방학이에요', message: '${classes.term.name} 수업을 볼 수 있어요.', label: '시간표 보기', onPressed: open);
    }
    final next = nextClass(classes.courses, now);
    if (next == null) {
      return _Notice(
        title: classes.courses.isEmpty ? '이번 학기에 듣는 강의가 없어요' : '시간이 정해진 강의가 없어요',
        message: '아래에서 시간표를 미리 짜 보세요.',
        label: '시간표 보기',
        onPressed: open,
      );
    }
    return _Lessons(courses: classes.courses, now: now, next: next, onOpen: open);
  }
}

class _Lessons extends StatelessWidget {
  const _Lessons({required this.courses, required this.now, required this.next, required this.onOpen});

  final List<CurrentCourse> courses;
  final DateTime now;
  final ({String label, Lesson lesson, bool today}) next;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final day = weekdayNames[now.weekday % 7];
    final today = lessonsOf(courses).where((lesson) => lesson.day == day).toList()
      ..sort((a, b) => hoursOf(a.start).compareTo(hoursOf(b.start)));
    final lesson = next.lesson;
    final title = next.today && next.label == '다음 수업' ? '다음 수업은\n${lesson.start}에 시작해요' : next.label;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: _side,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${now.month}월 ${now.day}일 $day요일', style: textTheme.bodyMedium),
              Text(keepWords(title), style: textTheme.headlineMedium),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s12),
        for (final item in today) _row(item, isNext: item == lesson),
        if (!next.today) _row(lesson, isNext: true, label: '${lesson.day}요일'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
          child: Align(
            alignment: Alignment.centerLeft,
            child: AppLinkButton(label: '시간표 모두 보기', arrow: true, onPressed: onOpen),
          ),
        ),
      ],
    );
  }

  Widget _row(Lesson lesson, {required bool isNext, String? label}) => _LessonRow(
    lesson: lesson,
    tone: courses.indexWhere((course) => course.name == lesson.name),
    label: isNext ? label ?? next.label.replaceFirst('지금 수업 중이에요', '지금') : null,
  );
}

/// 수업 한 줄. [label]이 있으면 지금 듣거나 다음에 들을 수업이라 색으로 짚는다.
class _LessonRow extends StatelessWidget {
  const _LessonRow({required this.lesson, required this.tone, required this.label});

  final Lesson lesson;
  final int tone;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final label = this.label;
    final accent = textTheme.bodyMedium?.copyWith(color: colors.fgBrand, fontWeight: AppFont.bold);
    return MergeSemantics(
      child: Container(
        color: label == null ? null : colors.bgBrandWeak,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s12),
        child: IntrinsicHeight(
          child: Row(
            spacing: AppSpace.s12,
            children: [
              Text(lesson.start, style: label == null ? textTheme.bodyMedium : accent),
              Container(
                width: AppSpace.s4,
                decoration: BoxDecoration(
                  color: label == null ? colors.lessonTones[tone % colors.lessonTones.length] : colors.fgBrand,
                  borderRadius: BorderRadius.circular(AppRadius.r1),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(keepWords(lesson.name), style: textTheme.bodyLarge),
                    Text(lesson.room ?? '강의실이 아직 없어요', style: textTheme.bodyMedium),
                  ],
                ),
              ),
              if (label != null) Text(label, style: accent),
            ],
          ),
        ),
      ),
    );
  }
}

/// 보여 줄 수업이 없을 때의 까닭과 할 일.
class _Notice extends StatelessWidget {
  const _Notice({required this.title, required this.message, required this.label, required this.onPressed});

  final String title;
  final String message;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: _side,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(keepWords(title), style: textTheme.headlineMedium),
          const SizedBox(height: AppSpace.s4),
          Text(keepWords(message), style: textTheme.bodyMedium),
          const SizedBox(height: AppSpace.s16),
          AppButton(label: label, compact: true, onPressed: onPressed),
        ],
      ),
    );
  }
}
