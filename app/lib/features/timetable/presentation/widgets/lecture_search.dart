import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../me/presentation/widgets/formats.dart';
import '../../domain/entities/timetable.dart';
import '../../timetable_providers.dart';
import 'lecture_button.dart';

/// 처음 보이는 과목 수와 더 볼 때 늘어나는 수.
const _courseStep = 8, _moreStep = 16;

/// 개설 강의 찾기. 분반은 과목으로 묶어 접어 둔다. 찾는 말이 없으면 내 학과의 강의를 보여 준다. 함께 들을 수 없는 강의는 넣는 대신 이유를 적는다.
class LectureSearch extends ConsumerStatefulWidget {
  const LectureSearch({
    super.key,
    required this.term,
    required this.initialQuery,
    required this.chosen,
    required this.busy,
    required this.onQuery,
    required this.onPreview,
    required this.onClose,
    required this.onAdd,
    required this.onDrop,
  });

  final Term term;
  final String initialQuery;
  final List<Lecture> chosen;
  final bool busy;
  final ValueChanged<String> onQuery;

  /// 분반을 누르면 시간표에 들어갈 자리를 먼저 보인다. 지울 때는 null이다.
  final ValueChanged<Lecture?> onPreview;
  final VoidCallback onClose;
  final ValueChanged<Lecture> onAdd;
  final ValueChanged<Lecture> onDrop;

  @override
  ConsumerState<LectureSearch> createState() => _LectureSearchState();
}

class _LectureSearchState extends ConsumerState<LectureSearch> {
  late final _input = TextEditingController(text: widget.initialQuery);
  Timer? _typing;
  int _request = 0;
  ({String query, LectureSearchResult result})? _found;
  String? _error;
  bool _onlyFree = false;
  String? _category;
  String? _opened;
  int _shownCount = _courseStep;

  @override
  void initState() {
    super.initState();
    _search(widget.initialQuery);
  }

  @override
  void dispose() {
    _typing?.cancel();
    _input.dispose();
    super.dispose();
  }

  void _onChanged(String query) {
    widget.onQuery(query);
    _typing?.cancel();
    _typing = Timer(AppMotion.doubleTap, () => _search(query));
  }

  Future<void> _search(String query) async {
    final request = ++_request;
    try {
      final result = await ref.read(timetableRepositoryProvider).searchLectures(widget.term, query);
      // 늦게 온 앞의 답은 버린다
      if (!mounted || request != _request) return;
      setState(() {
        _found = (query: query, result: result);
        _category = null;
        _shownCount = _courseStep;
        _error = null;
      });
    } catch (error) {
      if (mounted && request == _request) setState(() => _error = errorMessageOf(error));
    }
  }

  bool _has(Lecture lecture) => widget.chosen.any((it) => it.key == lecture.key);

  String _status(int courseCount, int lectureCount) {
    if (_error case final error?) return error;
    final found = _found;
    if (found == null) return '강의를 불러오고 있어요.';
    if (courseCount == 0) return '맞는 강의를 찾지 못했어요. 다른 말로 찾거나 고른 조건을 풀어 보세요.';
    final more = found.result.total > found.result.lectures.length ? '예요. 더 자세히 적으면 좁혀져요.' : '';
    return '${found.query.isEmpty ? '내 학과의 ' : ''}과목 $courseCount개, 분반 $lectureCount개$more';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final lectures = _found?.result.lectures ?? const <Lecture>[];
    final categories = {for (final it in lectures) it.category};
    final matched = [
      for (final it in lectures)
        if ((_category == null || it.category == _category) &&
            (!_onlyFree || _has(it) || conflictOf(it, widget.chosen) == null))
          it,
    ];
    final byCourse = <String, List<Lecture>>{};
    for (final it in matched) {
      (byCourse[it.courseNumber] ??= []).add(it);
    }
    final courses = byCourse.values.toList();
    // 다음 학기는 시간이 나중에 올라와서 대부분 비어 있을 수 있다
    final mostlyUnscheduled = lectures.where((it) => it.slots.isEmpty).length > lectures.length / 2;
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s24),
      children: [
        Row(
          children: [
            Expanded(child: Text('강의 찾기', style: textTheme.titleLarge)),
            AppLinkButton(label: '접기', onPressed: widget.onClose),
          ],
        ),
        AppTextField(
          hint: '과목, 교수, 학과 이름이나 학수번호',
          controller: _input,
          textInputAction: TextInputAction.search,
          onChanged: _onChanged,
        ),
        const SizedBox(height: AppSpace.s10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            spacing: AppSpace.s6,
            children: [
              AppChip(label: '넣을 수 있는 강의만', selected: _onlyFree, onTap: () => setState(() => _onlyFree = !_onlyFree)),
              if (categories.length > 1)
                for (final it in categories)
                  AppChip(
                    label: it,
                    selected: it == _category,
                    onTap: () => setState(() => _category = it == _category ? null : it),
                  ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s10),
        Semantics(
          liveRegion: true,
          child: Text(keepWords(_status(courses.length, matched.length)), style: textTheme.bodyMedium),
        ),
        if (mostlyUnscheduled)
          Text(keepWords('아직 시간이 정해지지 않은 강의가 많아요. 시간이 없으면 겹치는지 확인할 수 없어요.'), style: textTheme.bodyMedium),
        for (final sections in courses.take(_shownCount)) ...[_course(context, sections), const Divider(height: 1)],
        if (courses.length > _shownCount) ...[
          const SizedBox(height: AppSpace.s12),
          AppButton(label: '과목 더 보기', neutral: true, onPressed: () => setState(() => _shownCount += _moreStep)),
        ],
      ],
    );
  }

  Widget _course(BuildContext context, List<Lecture> sections) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    final course = sections.first;
    final isOpen = _opened == course.courseNumber;
    final mine = sections.where(_has).firstOrNull;
    final isBlocked = mine == null && sections.every((it) => conflictOf(it, widget.chosen) != null);
    final hasManyDepartments = sections.any((it) => it.department != course.department);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          expanded: isOpen,
          child: InkWell(
            onTap: () {
              setState(() => _opened = isOpen ? null : course.courseNumber);
              widget.onPreview(null);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
              child: Row(
                spacing: AppSpace.s8,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(course.name, style: textTheme.bodyLarge),
                        Text(
                          '${course.courseNumber} · ${course.category} · ${creditText(course.credits)}학점',
                          style: textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    mine != null
                        ? '${mine.section}분반 넣었어요'
                        : isBlocked
                        ? '넣은 강의와 겹쳐요'
                        : '분반 ${sections.length}개',
                    style: textTheme.bodyMedium?.copyWith(color: mine == null ? null : colors.fgBrand),
                  ),
                  AnimatedRotation(
                    turns: isOpen ? .5 : 0,
                    duration: AppMotion.of(context, AppMotion.fast),
                    child: const LineIcon('m6 9 6 6 6-6', size: AppSpace.s20),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (isOpen)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s10),
            child: Material(
              color: colors.bgNeutralWeak,
              borderRadius: BorderRadius.circular(AppRadius.r3),
              clipBehavior: Clip.antiAlias,
              child: Column(children: [for (final it in sections) _section(context, it, hasManyDepartments)]),
            ),
          ),
      ],
    );
  }

  Widget _section(BuildContext context, Lecture lecture, bool showsDepartment) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    final has = _has(lecture);
    final conflict = has ? null : conflictOf(lecture, widget.chosen);
    final review = _found!.result.reviews
        .where((it) => it.courseNumber == lecture.courseNumber && it.instructor == lecture.instructor)
        .firstOrNull;
    final name = '${lecture.name} ${lecture.section}분반';
    return InkWell(
      onTap: () => widget.onPreview(has || conflict != null ? null : lecture),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpace.s12, AppSpace.s8, AppSpace.s8, AppSpace.s8),
        child: Row(
          spacing: AppSpace.s10,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      text: '${lecture.section}분반 ',
                      style: TextStyle(
                        fontWeight: AppFont.bold,
                        color: conflict == null ? colors.fgNeutral : colors.fgMuted,
                      ),
                      children: [
                        TextSpan(
                          text: timeText(lecture.slots),
                          style: const TextStyle(fontWeight: AppFont.regular),
                        ),
                      ],
                    ),
                    style: textTheme.bodyMedium,
                  ),
                  Text(
                    [
                      lecture.instructor.isEmpty ? '교수 미정' : lecture.instructor,
                      if (lecture.room.isNotEmpty) lecture.room,
                      if (showsDepartment) lecture.department,
                    ].join(' · '),
                    style: textTheme.bodyMedium,
                  ),
                  if (review != null)
                    InkWell(
                      onTap: () => context.push(
                        '/reviews/${Uri.encodeComponent(lecture.courseNumber)}/${Uri.encodeComponent(lecture.instructor)}',
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
                        child: Text(
                          '★ ${review.averageRating.toStringAsFixed(1)} · 강의평 ${review.reviewCount}개',
                          style: textTheme.bodyMedium?.copyWith(decoration: TextDecoration.underline),
                        ),
                      ),
                    ),
                  if (conflict != null) Text(conflict, style: textTheme.bodyMedium?.copyWith(color: colors.fgBrand)),
                ],
              ),
            ),
            if (has)
              LectureButton(
                label: '빼기',
                semanticsLabel: '$name 빼기',
                onPressed: widget.busy ? null : () => widget.onDrop(lecture),
              )
            else if (conflict == null)
              LectureButton(
                label: '넣기',
                semanticsLabel: '$name 넣기',
                isMain: true,
                onPressed: widget.busy ? null : () => widget.onAdd(lecture),
              ),
          ],
        ),
      ),
    );
  }
}
