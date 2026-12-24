import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/links/school_app.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../app_status/presentation/open_attendance.dart';
import '../../../me/domain/entities/academic.dart' show CurrentCourse;
import '../../../me/presentation/widgets/formats.dart';
import '../../../me/presentation/widgets/timetable_grid.dart';
import '../../domain/entities/timetable.dart';
import '../providers/timetables_provider.dart';
import '../widgets/lecture_search.dart';
import '../widgets/lecture_sheet.dart';
import '../widgets/name_sheet.dart';
import '../widgets/timetable_picker.dart';

/// 강의 찾기가 덮는 높이. 남은 위쪽에 시간표가 보인다.
const _searchPortion = .58;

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
  Lecture? _preview;

  TimetablesNotifier get _notifier => ref.read(timetablesProvider.notifier);

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      if (mounted) {
        AppHaptics.error();
        showErrorNotice(context, errorMessageOf(error));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _create(Term term, List<String> keys) => _run(() async {
    final names = {
      for (final row in ref.read(timetablesProvider).requireValue.timetables)
        if (row.year == term.year && row.termCode == term.code) row.name,
    };
    var number = 1;
    while (names.contains('시간표 $number')) {
      number++;
    }
    final made = await _notifier.save(null, term: term, name: '시간표 $number', keys: keys);
    if (mounted) {
      setState(() {
        _term = term;
        _pickedId = made.id;
      });
    }
  });

  Future<void> _save(Term term, Timetable timetable, {String? name, List<String>? keys}) => _run(() async {
    await _notifier.save(
      timetable.id,
      term: term,
      name: name ?? timetable.name,
      keys: keys ?? [for (final lecture in timetable.lectures) lecture.key],
    );
  });

  Future<void> _setMain(Timetable timetable) => _run(() async {
    await _notifier.setMain(timetable);
    if (mounted) showNotice(context, '대표 시간표로 정했어요');
  });

  Future<void> _attend() async {
    if (await openAttendance(ProviderScope.containerOf(context)) || await openSchoolAppStore() || !mounted) return;
    showErrorNotice(context, '스토어를 열지 못했어요. 스토어에서 세종대학교 통합 모바일 앱을 찾아 주세요.');
  }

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

  Future<void> _choose(Timetables data, Term term, String? pickedId) async {
    final pick = await showTimetablePicker(context, data, term, pickedId);
    if (pick == null || !mounted) return;
    setState(() {
      _term = pick.term;
      _pickedId = pick.id;
      _query = '';
      _closeSearch();
    });
    if (pick.isNew) await _create(pick.term, const []);
  }

  void _closeSearch() {
    _searching = false;
    _preview = null;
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
            : const _Waiting(),
      );
    }
    final (:terms, :timetables, attending: _) = data;
    final term = terms.contains(_term) ? _term! : terms.first;
    final mine = [
      for (final row in timetables)
        if (row.year == term.year && row.termCode == term.code) row,
    ];
    final picked = mine.where((row) => row.id == _pickedId).firstOrNull ?? mine.firstOrNull;
    final lectures = picked?.lectures ?? const <Lecture>[];
    // 아직 시간표가 없으면 첫 강의를 넣을 때 만든다
    void add(Lecture lecture) {
      setState(() => _preview = null);
      AppHaptics.light();
      final keys = [for (final row in lectures) row.key, lecture.key];
      picked == null ? _create(term, keys) : _save(term, picked, keys: keys);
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

    final isPast = terms.indexOf(term) >= openTermCount;
    return BackScaffold(
      title: title,
      onBack: _searching ? () => setState(_closeSearch) : null,
      body: LayoutBuilder(
        builder: (context, constraints) {
          // 키보드가 뜨면 남는 자리가 좁아 찾기만 보인다
          final isTyping = View.of(context).viewInsets.bottom > 0;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _timetable(context, data, term, picked, isPast, drop)),
              if (_searching && !isPast)
                Container(
                  height: isTyping ? constraints.maxHeight : constraints.maxHeight * _searchPortion,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: context.colors.bgDefault,
                    border: Border(top: BorderSide(color: context.colors.strokeWeak)),
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.bubble)),
                  ),
                  child: LectureSearch(
                    key: ValueKey(term),
                    term: term,
                    initialQuery: _query,
                    chosen: lectures,
                    busy: _busy,
                    onQuery: (query) => _query = query,
                    onPreview: (lecture) => setState(() => _preview = lecture),
                    onClose: () => setState(_closeSearch),
                    onAdd: add,
                    onDrop: drop,
                  ),
                )
              else if (!isPast)
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, AppSpace.s12),
                  child: AppButton(label: '강의 찾기', onPressed: () => setState(() => _searching = true)),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _timetable(
    BuildContext context,
    Timetables data,
    Term term,
    Timetable? picked,
    bool isPast,
    ValueChanged<Lecture> drop,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    final lectures = picked?.lectures ?? const <Lecture>[];
    final credits = lectures.fold<num>(0, (sum, lecture) => sum + lecture.credits);
    final unscheduled = [
      for (final lecture in lectures)
        if (lecture.slots.isEmpty) lecture,
    ];
    Future<void> view(Lecture lecture) async {
      if (await showLectureSheet(context, lecture) ?? false) drop(lecture);
    }

    final preview = _preview;
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s4, AppSpace.s20, AppSpace.s20),
      children: [
        if (data.attending case final attending? when DateTime.now().isBefore(attending.until)) ...[
          AppButton(label: '${attending.name} 출석하러 가기', onPressed: _attend),
          const SizedBox(height: AppSpace.s8),
          Text(keepWords('세종대 앱의 서비스 > 전자출결에서 할 수 있어요.'), style: textTheme.bodyMedium),
          const SizedBox(height: AppSpace.s16),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: AppSpace.s12,
          children: [
            Expanded(
              child: Semantics(
                button: true,
                child: InkWell(
                  onTap: _busy ? null : () => _choose(data, term, picked?.id),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${term.year}년 ${term.name}${picked?.main ?? false ? ' · 대표' : ''}',
                        style: textTheme.labelLarge?.copyWith(color: colors.fgBrand),
                      ),
                      Row(
                        spacing: AppSpace.s6,
                        children: [
                          Flexible(child: Text(picked?.name ?? '새 시간표', style: textTheme.headlineSmall)),
                          const LineIcon('m6 9 6 6 6-6', size: AppSpace.s20),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Text.rich(
              TextSpan(
                text: '${lectures.length}과목 ',
                children: [
                  TextSpan(
                    text: '${creditText(credits)}학점',
                    style: TextStyle(color: colors.fgBrand),
                  ),
                ],
              ),
              style: textTheme.labelLarge,
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s12),
        TimetableGrid(
          courses: [for (final lecture in lectures) _courseOf(lecture), if (preview != null) _courseOf(preview)],
          marks: [
            for (final (index, lecture) in lectures.indexed)
              (code: _codeOf(lecture), tone: index, isPreview: false, onTap: () => view(lecture)),
            if (preview != null) (code: _codeOf(preview), tone: 0, isPreview: true, onTap: null),
          ],
        ),
        if (unscheduled.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s16),
          Text('시간이 정해지지 않은 강의', style: textTheme.bodyMedium?.copyWith(fontWeight: AppFont.bold)),
          const SizedBox(height: AppSpace.s8),
          Wrap(
            spacing: AppSpace.s8,
            runSpacing: AppSpace.s8,
            children: [
              for (final lecture in unscheduled)
                AppChip(
                  label: '${lecture.name}\n${lecture.courseNumber} · ${lecture.section}분반',
                  selected: false,
                  onTap: () => view(lecture),
                ),
            ],
          ),
        ],
        if (lectures.isEmpty && !isPast) ...[
          const SizedBox(height: AppSpace.s16),
          Text(keepWords('강의를 찾아 넣어 보세요. 넣고 뺄 때마다 저장돼요.'), style: textTheme.bodyMedium),
        ],
        if (picked != null && picked.missingCount > 0) ...[
          const SizedBox(height: AppSpace.s12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
            decoration: BoxDecoration(color: colors.bgNeutralWeak, borderRadius: BorderRadius.circular(AppRadius.r3)),
            child: Text(keepWords('넣은 강의 ${picked.missingCount}개가 학교 개설 강의에서 사라졌어요.'), style: textTheme.bodyMedium),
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
              if (!picked.main) AppLinkButton(label: '대표로 정하기', onPressed: _busy ? null : () => _setMain(picked)),
              AppLinkButton(label: '이름 바꾸기', onPressed: _busy ? null : () => _rename(term, picked)),
              AppLinkButton(label: '시간표 지우기', onPressed: _busy ? null : () => _delete(picked)),
            ],
          ),
        ],
        if (!isPast) ...[
          const SizedBox(height: AppSpace.s12),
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
        ],
      ],
    );
  }

  CurrentCourse _courseOf(Lecture lecture) => (
    name: lecture.name,
    credits: lecture.credits,
    slots: [
      for (final slot in lecture.slots)
        (day: slot.day, start: slot.start, end: slot.end, room: lecture.room.isEmpty ? null : lecture.room),
    ],
  );

  String _codeOf(Lecture lecture) => '${lecture.courseNumber}\n${lecture.section}분반';
}

class _Waiting extends StatelessWidget {
  const _Waiting();

  @override
  Widget build(BuildContext context) => const SkeletonPage(
    padding: EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s4, AppSpace.s20, AppSpace.s20),
    children: [
      SkeletonLine(.3),
      SizedBox(height: AppSpace.s8),
      SkeletonLine(.45, height: 26),
      SizedBox(height: AppSpace.s16),
      TimetableGrid(courses: [], marks: []),
      SizedBox(height: AppSpace.s16),
      Skeleton(height: 72, radius: AppRadius.r4),
    ],
  );
}
