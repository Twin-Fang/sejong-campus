import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/links/school_app.dart';
import '../../../../core/settings/app_settings.dart';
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
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../app_status/presentation/open_attendance.dart';
import '../../../classroom/presentation/providers/classroom_data_providers.dart' show isSchoolDisconnected;
import '../../../classroom/presentation/widgets/school_connect_view.dart';
import '../../../community/presentation/widgets/choice_sheet.dart';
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

const _morePath = 'M6 12v.1M12 12v.1M18 12v.1';
const _wandPath = 'M4 20 15 9M17 3v4M15 5h4M9 4v2M8 5h2';
const _searchPath = 'M10.5 4a6.5 6.5 0 1 0 0 13a6.5 6.5 0 0 0 0-13M15.5 15.5 20 20';
const _clockPath = 'M12 4a8 8 0 1 0 0 16a8 8 0 0 0 0-16M12 7.5V12l3 2';
const _nextPath = 'M9 6l6 6-6 6';

enum _Action { fields, main, rename, delete }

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
  bool _importing = false;

  /// 학교 접속이 끊겨 비밀번호를 다시 받아야 한다.
  bool _disconnected = false;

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

  Future<void> _importTaken() => _run(() async {
    setState(() => _importing = true);
    try {
      final fresh = await _notifier.importTaken();
      if (!mounted) return;
      if (fresh.isEmpty) return showNotice(context, '들은 시간표를 이미 모두 가져왔어요');
      // 가져온 것 가운데 가장 최근 학기를 연다
      final terms = ref.read(timetablesProvider).requireValue.terms;
      final newest = terms.firstWhere((term) => fresh.any((row) => _isFor(row, term)));
      setState(() {
        _term = newest;
        _pickedId = fresh.firstWhere((row) => _isFor(row, newest)).id;
        _closeSearch();
      });
      showNotice(context, '들은 시간표 ${fresh.length}개를 가져왔어요');
    } catch (error) {
      if (!isSchoolDisconnected(error)) rethrow;
      if (mounted) setState(() => _disconnected = true);
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  });

  bool _isFor(Timetable timetable, Term term) => timetable.year == term.year && timetable.termCode == term.code;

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
    if (pick.isImport) return _importTaken();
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

  Future<void> _openMenu(Term term, Timetable? picked) async {
    final action = await showChoiceSheet<_Action>(
      context,
      title: picked?.name ?? '새 시간표',
      choices: [
        (value: _Action.fields, label: '칸에 보여 줄 내용', detail: null),
        if (picked != null) ...[
          if (!picked.main) (value: _Action.main, label: '대표로 정하기', detail: null),
          (value: _Action.rename, label: '이름 바꾸기', detail: null),
          (value: _Action.delete, label: '시간표 지우기', detail: null),
        ],
      ],
    );
    if (action == null || !mounted) return;
    switch (action) {
      case _Action.fields:
        await showAppBottomSheet<void>(context, builder: (_) => const _FieldsSheet());
      case _Action.main:
        await _setMain(picked!);
      case _Action.rename:
        await _rename(term, picked!);
      case _Action.delete:
        await _delete(picked!);
    }
  }

  void _openSearch() => setState(() => _searching = true);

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
    if (_disconnected) {
      return BackScaffold(
        title: title,
        onBack: () => setState(() => _disconnected = false),
        body: SchoolConnectView(
          onConnected: () {
            setState(() => _disconnected = false);
            _importTaken();
          },
        ),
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
      actions: [
        IconButton(
          tooltip: '시간표 더 보기',
          onPressed: _busy ? null : () => _openMenu(term, picked),
          icon: const LineIcon(_morePath),
        ),
      ],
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
              else if (lectures.isNotEmpty)
                _tools(term, picked!, isPast),
            ],
          );
        },
      ),
    );
  }

  /// 아래에 붙는 도구 줄. 지난 학기는 새로 짤 수 없어 연습만 있다.
  Widget _tools(Term term, Timetable picked, bool isPast) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: context.colors.strokeWeak)),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8, vertical: AppSpace.s6),
      child: Row(
        children: [
          if (!isPast) ...[
            _Tool('마법사', _wandPath, onTap: _busy ? null : () => _openWizard(term)),
            _Tool('강의 찾기', _searchPath, accent: true, onTap: _openSearch),
          ],
          _Tool(
            '신청 연습',
            _clockPath,
            onTap: () => context.push(Uri(path: '/registration', queryParameters: {'timetable': picked.id}).toString()),
          ),
        ],
      ),
    ),
  );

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
    final settings = ref.watch(appSettingsProvider);
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s4, AppSpace.s20, AppSpace.s20),
      children: [
        if (data.attending case final attending? when DateTime.now().isBefore(attending.until)) ...[
          AppButton(label: '${attending.name} 출석하러 가기', onPressed: _attend),
          const SizedBox(height: AppSpace.s8),
          Text(keepWords('세종대 앱의 서비스 > 전자출결에서 할 수 있어요.'), style: textTheme.bodyMedium),
          const SizedBox(height: AppSpace.s16),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: Semantics(
            button: true,
            child: InkWell(
              onTap: _busy ? null : () => _choose(data, term, picked?.id),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpace.s6,
                  children: [
                    Flexible(child: Text(picked?.name ?? '새 시간표', style: textTheme.headlineSmall)),
                    const LineIcon('m6 9 6 6 6-6', size: AppSpace.s20),
                  ],
                ),
              ),
            ),
          ),
        ),
        Text.rich(
          TextSpan(
            text: '${term.year}년 ${term.name}${picked?.main ?? false ? ' · 대표' : ''} · ${lectures.length}과목 ',
            children: [
              TextSpan(
                text: '${creditText(credits)}학점',
                style: TextStyle(fontWeight: AppFont.bold, color: colors.fgNeutral),
              ),
            ],
          ),
          style: textTheme.bodyMedium,
        ),
        if (lectures.isEmpty && !isPast && !_searching)
          _Start(
            term: term,
            onWizard: _busy ? null : () => _openWizard(term),
            onSearch: _openSearch,
            onImport: _busy ? null : _importTaken,
            importing: _importing,
          )
        else ...[
          const SizedBox(height: AppSpace.s12),
          ListenableBuilder(
            listenable: settings,
            builder: (_, _) => TimetableGrid(
              showsNow: isRunning(term.year, term.code),
              courses: [for (final lecture in lectures) _courseOf(lecture), if (preview != null) _courseOf(preview)],
              marks: [
                for (final lecture in lectures)
                  (
                    code: _codeOf(lecture),
                    notes: _notesOf(lecture, settings.lessonFields),
                    isPreview: false,
                    onTap: () => view(lecture),
                  ),
                if (preview != null)
                  (
                    code: _codeOf(preview),
                    notes: _notesOf(preview, settings.lessonFields),
                    isPreview: true,
                    onTap: null,
                  ),
              ],
            ),
          ),
        ],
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
        if (picked != null && picked.missingCount > 0) ...[
          const SizedBox(height: AppSpace.s12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
            decoration: BoxDecoration(color: colors.bgNeutralWeak, borderRadius: BorderRadius.circular(AppRadius.r3)),
            child: Text(keepWords('넣은 강의 ${picked.missingCount}개가 학교 개설 강의에서 사라졌어요.'), style: textTheme.bodyMedium),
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

  String _codeOf(Lecture lecture) => '${lecture.courseNumber}-${lecture.section}';

  List<String> _notesOf(Lecture lecture, Set<LessonField> fields) => [
    if (fields.contains(LessonField.room) && lecture.room.isNotEmpty) lecture.room,
    if (fields.contains(LessonField.instructor) && lecture.instructor.isNotEmpty) lecture.instructor,
    if (fields.contains(LessonField.code)) _codeOf(lecture),
  ];
}

class _Tool extends StatelessWidget {
  const _Tool(this.label, this.path, {required this.onTap, this.accent = false});

  final String label;
  final String path;
  final VoidCallback? onTap;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final color = accent ? context.colors.fgBrand : context.colors.fgNeutral;
    return Expanded(
      child: Semantics(
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.r3),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpace.s4,
              children: [
                LineIcon(path, color: color),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(color: color, fontWeight: AppFont.bold),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 아직 넣은 강의가 없을 때 무엇부터 할지 고른다.
class _Start extends StatelessWidget {
  const _Start({
    required this.term,
    required this.onWizard,
    required this.onSearch,
    required this.onImport,
    required this.importing,
  });

  final Term term;
  final VoidCallback? onWizard;
  final VoidCallback onSearch;
  final VoidCallback? onImport;
  final bool importing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpace.s28),
        Text(keepWords('${term.year}년 ${term.name} 시간표를 짜 볼까요?'), style: textTheme.headlineSmall),
        const SizedBox(height: AppSpace.s6),
        Text('넣고 뺄 때마다 저장돼요.', style: textTheme.bodyMedium),
        const SizedBox(height: AppSpace.s16),
        _choice(context, _wandPath, '마법사로 만들기', '원하는 것을 적으면 겹치지 않게 만들어요.', context.colors.bgBrandWeak, onWizard),
        const SizedBox(height: AppSpace.s10),
        _choice(context, _searchPath, '직접 강의 찾기', '과목이나 교수 이름으로 찾아 넣어요.', context.colors.bgNeutralWeak, onSearch),
        const SizedBox(height: AppSpace.s10),
        _choice(
          context,
          _clockPath,
          importing ? '가져오고 있어요' : '지난 시간표 가져오기',
          '학교에서 들은 과목을 학기별로 가져와요.',
          context.colors.bgNeutralWeak,
          onImport,
        ),
      ],
    );
  }

  Widget _choice(BuildContext context, String icon, String title, String detail, Color color, VoidCallback? onTap) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(AppRadius.r4),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s20),
          child: Row(
            spacing: AppSpace.s14,
            children: [
              LineIcon(icon, size: 30, color: context.colors.fgBrand),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: textTheme.titleLarge),
                    Text(keepWords(detail), style: textTheme.bodyMedium),
                  ],
                ),
              ),
              LineIcon(_nextPath, size: AppSpace.s20, color: context.colors.fgBrand),
            ],
          ),
        ),
      ),
    );
  }
}

/// 칸에 과목명과 함께 보여 줄 것을 켜고 끈다. 고르는 대로 뒤의 시간표가 바뀐다.
class _FieldsSheet extends ConsumerWidget {
  const _FieldsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(appSettingsProvider);
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
            child: Text('칸에 보여 줄 내용', style: Theme.of(context).textTheme.headlineSmall),
          ),
          for (final (field, label) in const [
            (LessonField.code, '학수번호와 분반'),
            (LessonField.room, '강의실'),
            (LessonField.instructor, '교수'),
          ])
            AppSwitchRow(
              label: label,
              value: settings.lessonFields.contains(field),
              onChanged: (shown) => settings.setLessonField(field, shown: shown),
            ),
          const SizedBox(height: AppSpace.s16),
        ],
      ),
    );
  }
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
