import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../me/presentation/widgets/formats.dart';
import '../../domain/entities/timetable.dart';
import '../../timetable_providers.dart';
import 'lecture_button.dart';

/// 월수 09:00~10:30처럼 시간이 같은 요일을 묶는다.
String _timeText(List<LectureSlot> slots) {
  final days = <String, String>{};
  for (final slot in slots) {
    final time = '${slot.start}~${slot.end}';
    days[time] = '${days[time] ?? ''}${slot.day}';
  }
  if (days.isEmpty) return '시간 미정';
  return [for (final MapEntry(key: time, value: day) in days.entries) '$day $time'].join(', ');
}

/// 개설 강의 찾기. 찾는 말이 없으면 내 학과의 강의를 보여 준다. 함께 들을 수 없는 강의는 넣는 대신 이유를 적는다.
class LectureSearch extends ConsumerStatefulWidget {
  const LectureSearch({
    super.key,
    required this.term,
    required this.initialQuery,
    required this.chosen,
    required this.busy,
    required this.onQuery,
    required this.onAdd,
    required this.onDrop,
  });

  final Term term;
  final String initialQuery;
  final List<Lecture> chosen;
  final bool busy;
  final ValueChanged<String> onQuery;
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
        _error = null;
      });
    } catch (error) {
      if (mounted && request == _request) setState(() => _error = errorMessageOf(error));
    }
  }

  String get _status {
    if (_error case final error?) return error;
    final found = _found;
    if (found == null) return '강의를 불러오고 있어요.';
    final (:total, :lectures, reviews: _) = found.result;
    if (total == 0) return '맞는 강의를 찾지 못했어요. 다른 말로 찾아보세요.';
    final more = total > lectures.length ? ' 가운데 ${lectures.length}개예요. 더 자세히 적으면 좁혀져요.' : '';
    return '${found.query.isEmpty ? '내 학과의 ' : ''}강의 $total개$more';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final lectures = _found?.result.lectures ?? const <Lecture>[];
    // 다음 학기는 시간이 나중에 올라와서 대부분 비어 있을 수 있다
    final mostlyUnscheduled = lectures.where((it) => it.slots.isEmpty).length > lectures.length / 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s8,
            children: [
              AppTextField(
                label: '강의 찾기',
                hint: '과목, 교수, 학과 이름',
                controller: _input,
                textInputAction: TextInputAction.search,
                onChanged: _onChanged,
              ),
              Semantics(liveRegion: true, child: Text(keepWords(_status), style: textTheme.bodyMedium)),
              if (mostlyUnscheduled)
                Text(keepWords('아직 시간이 정해지지 않은 강의가 많아요. 시간이 없으면 겹치는지 확인할 수 없어요.'), style: textTheme.bodyMedium),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.only(bottom: AppSpace.s32),
            itemCount: lectures.length,
            separatorBuilder: (_, _) => const Divider(indent: AppSpace.s20, endIndent: AppSpace.s20),
            itemBuilder: (context, index) => _row(context, lectures[index]),
          ),
        ),
      ],
    );
  }

  Widget _row(BuildContext context, Lecture lecture) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    final has = widget.chosen.any((it) => it.key == lecture.key);
    final conflict = has ? null : conflictOf(lecture, widget.chosen);
    final review = _found!.result.reviews
        .where((it) => it.courseNumber == lecture.courseNumber && it.instructor == lecture.instructor)
        .firstOrNull;
    final name = '${lecture.name} ${lecture.section}분반';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s14),
      child: Row(
        spacing: AppSpace.s12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(lecture.name, style: textTheme.bodyLarge),
                Text(
                  '${_timeText(lecture.slots)}${lecture.room.isEmpty ? '' : ' · ${lecture.room}'}',
                  style: textTheme.bodyMedium,
                ),
                Text(
                  '${lecture.category} · ${creditText(lecture.credits)}학점 · ${lecture.section}분반 · '
                  '${lecture.instructor.isEmpty ? '교수 미정' : lecture.instructor} · ${lecture.department}',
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
              onPressed: widget.busy ? null : () => widget.onAdd(lecture),
            ),
        ],
      ),
    );
  }
}
