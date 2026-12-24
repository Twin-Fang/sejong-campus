import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_snack_bar.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../me/presentation/widgets/formats.dart';
import '../../../me/presentation/widgets/timetable_grid.dart';
import '../../domain/entities/timetable.dart';
import '../providers/timetables_provider.dart';
import '../widgets/lecture_button.dart';
import '../widgets/lecture_search.dart';
import '../widgets/name_sheet.dart';

/// 시간표 짜기. 학기를 고르고 개설 강의를 찾아 넣는다. 넣고 뺄 때마다 바로 저장된다.
class TimetablePage extends ConsumerStatefulWidget {
  const TimetablePage({super.key, this.query});

  /// 찾을 과목을 들고 왔으면 강의 찾기부터 연다.
  final String? query;

  @override
  ConsumerState<TimetablePage> createState() => _TimetablePageState();
}

class _TimetablePageState extends ConsumerState<TimetablePage> {
  Term? _term;
  String? _pickedId;
  late String _query = widget.query ?? '';
  late bool _searching = _query.isNotEmpty;
  bool _busy = false;

  TimetablesNotifier get _notifier => ref.read(timetablesProvider.notifier);

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      if (mounted) {
        AppHaptics.error();
        showNotice(context, errorMessageOf(error));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _create(Term term, List<Timetable> mine, List<String> keys) => _run(() async {
    final names = {for (final row in mine) row.name};
    var number = 1;
    while (names.contains('시간표 $number')) {
      number++;
    }
    final made = await _notifier.save(null, term: term, name: '시간표 $number', keys: keys);
    if (mounted) setState(() => _pickedId = made.id);
  });

  Future<void> _save(Term term, Timetable timetable, {String? name, List<String>? keys}) => _run(() async {
    await _notifier.save(
      timetable.id,
      term: term,
      name: name ?? timetable.name,
      keys: keys ?? [for (final lecture in timetable.lectures) lecture.key],
    );
  });

  // 마법사에서 저장하면 그 학기의 그 시간표를 연다
  Future<void> _openWizard(Term term) async {
    final saved = await context.push<Timetable>('/timetable/wizard?term=${term.year}-${term.code}');
    if (saved == null || !mounted) return;
    final terms = ref.read(timetablesProvider).value?.terms ?? const <Term>[];
    setState(() {
      _term = terms.where((it) => it.year == saved.year && it.code == saved.termCode).firstOrNull;
      _pickedId = saved.id;
    });
  }

  Future<void> _rename(Term term, Timetable timetable) async {
    final name = await showNameSheet(context, timetable.name);
    if (name != null && mounted) await _save(term, timetable, name: name);
  }

  Future<void> _delete(Timetable timetable) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '시간표를 지울까요?',
      message: '${timetable.name}의 강의도 함께 지워요. 지운 시간표는 되돌릴 수 없어요.',
      confirmLabel: '지우기',
    );
    if (!confirmed || !mounted) return;
    await _run(() async {
      await _notifier.delete(timetable.id);
      if (mounted) setState(() => _pickedId = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(timetablesProvider);
    const title = '시간표 짜기';
    final data = async.value;
    if (data == null || async.isReloading) {
      return BackScaffold(
        title: title,
        body: async.hasError && !async.isLoading
            ? MessageView.error(
                async.error!,
                title: '시간표를 불러오지 못했어요',
                onRetry: () => ref.invalidate(timetablesProvider),
              )
            : const SkeletonList(),
      );
    }
    final (:terms, :timetables) = data;
    final term = terms.contains(_term) ? _term! : terms.first;
    final mine = [
      for (final row in timetables)
        if (row.year == term.year && row.termCode == term.code) row,
    ];
    final picked = mine.where((row) => row.id == _pickedId).firstOrNull ?? mine.firstOrNull;
    final lectures = picked?.lectures ?? const <Lecture>[];
    // 아직 시간표가 없으면 첫 강의를 넣을 때 만든다
    void add(Lecture lecture) {
      AppHaptics.light();
      final keys = [for (final row in lectures) row.key, lecture.key];
      picked == null ? _create(term, mine, keys) : _save(term, picked, keys: keys);
    }

    void drop(Lecture lecture) {
      if (picked == null) return;
      AppHaptics.light();
      _save(
        term,
        picked,
        keys: [
          for (final row in lectures)
            if (row.key != lecture.key) row.key,
        ],
      );
    }

    if (_searching) {
      return BackScaffold(
        title: '강의 찾기',
        onBack: () => setState(() => _searching = false),
        body: LectureSearch(
          term: term,
          initialQuery: _query,
          chosen: lectures,
          busy: _busy,
          onQuery: (query) => _query = query,
          onAdd: add,
          onDrop: drop,
        ),
      );
    }
    return BackScaffold(
      title: title,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: _timetable(context, terms, term, mine, picked, drop)),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, AppSpace.s12),
            child: AppButton(label: '강의 찾기', onPressed: () => setState(() => _searching = true)),
          ),
        ],
      ),
    );
  }

  Widget _timetable(
    BuildContext context,
    List<Term> terms,
    Term term,
    List<Timetable> mine,
    Timetable? picked,
    void Function(Lecture) drop,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    final lectures = picked?.lectures ?? const <Lecture>[];
    final credits = lectures.fold<num>(0, (sum, lecture) => sum + lecture.credits);
    final unscheduled = [
      for (final lecture in lectures)
        if (lecture.slots.isEmpty) lecture.name,
    ];
    return ListView(
      padding: const EdgeInsets.all(AppSpace.s20),
      children: [
        Text(keepWords('학교에 올라온 개설 강의를 찾아 넣어 보세요. 넣고 뺄 때마다 저장돼요.'), style: textTheme.bodyMedium),
        const SizedBox(height: AppSpace.s16),
        Wrap(
          spacing: AppSpace.s8,
          runSpacing: AppSpace.s8,
          children: [
            for (final it in terms)
              AppChip(
                label: '${it.year}년 ${it.name}',
                selected: it == term,
                onTap: () => setState(() {
                  _term = it;
                  _pickedId = null;
                  _query = '';
                }),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.s12),
        Wrap(
          spacing: AppSpace.s8,
          runSpacing: AppSpace.s8,
          children: [
            for (final row in mine)
              AppChip(label: row.name, selected: row.id == picked?.id, onTap: () => setState(() => _pickedId = row.id)),
            AppChip(label: '새 시간표', selected: false, onTap: _busy ? null : () => _create(term, mine, const [])),
          ],
        ),
        const SizedBox(height: AppSpace.s16),
        Material(
          color: colors.bgBrandWeak,
          borderRadius: BorderRadius.circular(AppRadius.r4),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _busy ? null : () => _openWizard(term),
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.s16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('마법사로 만들기', style: textTheme.bodyLarge?.copyWith(color: colors.fgBrand)),
                  Text(keepWords('원하는 것을 적으면 겹치지 않는 시간표를 만들어 드려요.'), style: textTheme.bodyMedium),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s24),
        Row(
          spacing: AppSpace.s12,
          children: [
            Expanded(child: Text(keepWords(picked?.name ?? '아직 만든 시간표가 없어요'), style: textTheme.titleLarge)),
            Text('${creditText(credits)}학점', style: textTheme.titleLarge?.copyWith(color: colors.fgBrand)),
          ],
        ),
        if (lectures.any((lecture) => lecture.slots.isNotEmpty)) ...[
          const SizedBox(height: AppSpace.s16),
          TimetableGrid(
            courses: [
              for (final lecture in lectures)
                (
                  name: lecture.name,
                  credits: lecture.credits,
                  slots: [
                    for (final slot in lecture.slots)
                      (
                        day: slot.day,
                        start: slot.start,
                        end: slot.end,
                        room: lecture.room.isEmpty ? null : lecture.room,
                      ),
                  ],
                ),
            ],
          ),
        ],
        if (unscheduled.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s16),
          Text(keepWords('시간이 정해지지 않은 강의: ${unscheduled.join(', ')}'), style: textTheme.bodyMedium),
        ],
        if (picked != null && picked.missingCount > 0) ...[
          const SizedBox(height: AppSpace.s12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
            decoration: BoxDecoration(color: colors.bgNeutralWeak, borderRadius: BorderRadius.circular(AppRadius.r3)),
            child: Text(keepWords('넣은 강의 ${picked.missingCount}개가 학교 개설 강의에서 사라졌어요.'), style: textTheme.bodyMedium),
          ),
        ],
        for (final (index, lecture) in lectures.indexed) ...[
          if (index > 0) const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
            child: Row(
              spacing: AppSpace.s12,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(lecture.name, style: textTheme.bodyLarge),
                      Text(
                        '${lecture.category} · ${creditText(lecture.credits)}학점 · ${lecture.section}분반 · '
                        '${lecture.instructor.isEmpty ? '교수 미정' : lecture.instructor}',
                        style: textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                LectureButton(
                  label: '빼기',
                  semanticsLabel: '${lecture.name} 빼기',
                  onPressed: _busy ? null : () => drop(lecture),
                ),
              ],
            ),
          ),
        ],
        if (picked != null) ...[
          const SizedBox(height: AppSpace.s8),
          Wrap(
            spacing: AppSpace.s16,
            children: [
              if (lectures.isNotEmpty)
                AppLinkButton(
                  label: '이 시간표로 수강신청 연습하기',
                  arrow: true,
                  onPressed: () =>
                      context.push(Uri(path: '/registration', queryParameters: {'timetable': picked.id}).toString()),
                ),
              AppLinkButton(label: '이름 바꾸기', onPressed: _busy ? null : () => _rename(term, picked)),
              AppLinkButton(label: '시간표 지우기', onPressed: _busy ? null : () => _delete(picked)),
            ],
          ),
        ],
      ],
    );
  }
}
