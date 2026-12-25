import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../me/presentation/widgets/formats.dart';
import '../../domain/entities/timetable.dart';
import '../../domain/entities/wizard.dart';
import '../../domain/repositories/timetable_repository.dart';
import '../../timetable_providers.dart';
import '../providers/timetables_provider.dart';
import '../widgets/lecture_button.dart';
import '../widgets/wizard_conditions.dart';
import '../widgets/wizard_result.dart';

const _firstSuggestions = 5;

/// 시간표 마법사. 원하는 것을 글로 적거나 칩으로 고르면 겹치지 않는 시간표를 만들고, 결과를 보면서 다시 고친다.
/// 저장하면 저장한 시간표를 앞 화면에 돌려준다.
class WizardPage extends ConsumerStatefulWidget {
  const WizardPage({super.key, this.termId});

  /// 시간표 짜기에서 고른 학기. `2026-20` 꼴이다.
  final String? termId;

  @override
  ConsumerState<WizardPage> createState() => _WizardPageState();
}

class _WizardPageState extends ConsumerState<WizardPage> {
  final _wish = TextEditingController();
  final _query = TextEditingController();
  final _scroll = ScrollController();
  Term? _term;
  WizardStart? _start;
  Object? _error;
  List<WizardCourse> _picked = const [];
  List<WizardCourse> _offers = const [];
  List<WizardCourse>? _found;
  bool _fill = false;
  bool _allOffers = false;
  WizardCondition _condition = const WizardCondition();
  List<String> _notes = const [];
  WizardPlans? _result;
  int _index = 0;
  bool _busy = false;
  bool _reading = false;

  TimetableRepository get _repository => ref.read(timetableRepositoryProvider);

  @override
  void initState() {
    super.initState();
    _open();
  }

  @override
  void dispose() {
    _wish.dispose();
    _query.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // 다음 학기가 먼저 온다
  Future<void> _open() async {
    setState(() => _error = null);
    try {
      final (:terms, timetables: _, attending: _) = await ref.read(timetablesProvider.future);
      if (!mounted) return;
      await _load(terms.where((it) => '${it.year}-${it.code}' == widget.termId).firstOrNull ?? terms.first);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  Future<void> _load(Term term) async {
    setState(() {
      _term = term;
      _start = null;
      _found = null;
      _error = null;
    });
    try {
      final start = await _repository.startWizard(term);
      if (!mounted || term != _term) return;
      setState(() {
        _start = start;
        _picked = start.required;
        _offers = start.suggested;
        // 무엇을 들었는지 모르면 이미 들은 과목으로 채울 수 있어 끈 채로 둔다
        _fill = start.verified;
      });
    } catch (error) {
      if (mounted && term == _term) setState(() => _error = error);
    }
  }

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
      if (error is AppException && error.reason == 'CREDIT_PRICE_CHANGED') await _reloadPrice();
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _reading = false;
        });
      }
    }
  }

  // 고른 과목과 조건은 두고 가격만 다시 받는다
  Future<void> _reloadPrice() async {
    try {
      final price = (await _repository.startWizard(_term!)).price;
      final now = _start;
      if (!mounted || now == null) return;
      setState(
        () => _start = (
          grade: now.grade,
          known: now.known,
          verified: now.verified,
          scheduled: now.scheduled,
          price: price,
          required: now.required,
          suggested: now.suggested,
        ),
      );
    } catch (_) {
      // 받지 못해도 서버가 다시 막아 다른 금액을 쓰지 않는다
    }
  }

  Future<void> _plan() async {
    final result = await _repository.plan(
      _term!,
      required: [for (final it in _picked) it.courseNumber],
      optional: [
        if (_fill)
          for (final it in _offers) it.courseNumber,
      ],
      condition: _condition,
    );
    if (!mounted) return;
    setState(() {
      _result = result;
      _index = 0;
    });
    // 아래의 조건을 바꿔 다시 만들어도 결과부터 보이게 한다
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _readWish() => _run(() async {
    final text = _wish.text.trim();
    if (text.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _reading = true);
    final wish = await _repository.readWish(_term!, text, _condition, _start!.price);
    if (!mounted) return;
    final has = {for (final it in _picked) it.courseNumber};
    setState(() {
      _condition = wish.condition;
      _notes = wish.unsupported;
      _picked = [
        for (final it in [..._picked, ...wish.add.where((it) => !has.contains(it.courseNumber))])
          if (!wish.remove.contains(it.courseNumber)) it,
      ];
      _offers = [
        for (final it in _offers)
          if (!wish.remove.contains(it.courseNumber)) it,
      ];
      _reading = false;
    });
    _wish.clear();
    if (_result != null) await _plan();
  });

  void _change(WizardCondition next) {
    setState(() => _condition = next);
    if (_result != null) _run(_plan);
  }

  void _pick(WizardCourse course) => setState(() {
    _picked = [..._picked, course];
    _offers = [
      for (final it in _offers)
        if (it.courseNumber != course.courseNumber) it,
    ];
  });

  void _drop(WizardCourse course) => setState(() {
    _picked = [
      for (final it in _picked)
        if (it != course) it,
    ];
    _offers = [course, ..._offers];
  });

  // 분반은 마법사가 고르므로 같은 과목은 한 번만 보인다
  Future<void> _search() => _run(() async {
    final query = _query.text.trim();
    if (query.isEmpty) return;
    final result = await _repository.searchLectures(_term!, query);
    if (!mounted) return;
    final byNumber = {for (final it in result.lectures.reversed) it.courseNumber: it};
    setState(
      () => _found = [
        for (final it in byNumber.values.toList().reversed)
          (
            courseNumber: it.courseNumber,
            name: it.name,
            credits: it.credits,
            reason: '${it.category} · ${it.department}',
          ),
      ],
    );
  });

  Future<void> _save(WizardPlan plan) => _run(() async {
    final term = _term!;
    final (terms: _, :timetables, attending: _) = await ref.read(timetablesProvider.future);
    final names = {
      for (final it in timetables)
        if (it.year == term.year && it.termCode == term.code) it.name,
    };
    var number = 1;
    while (names.contains('마법사 $number')) {
      number++;
    }
    final saved = await ref
        .read(timetablesProvider.notifier)
        .save(null, term: term, name: '마법사 $number', keys: [for (final it in plan.lectures) it.key]);
    if (!mounted) return;
    AppHaptics.light();
    showNotice(context, "'${saved.name}'으로 저장했어요.");
    context.canPop() ? context.pop(saved) : context.go('/timetable');
  });

  @override
  Widget build(BuildContext context) {
    // 화면이 떠 있는 동안 시간표 목록을 버리지 않게 한다
    final terms = ref.watch(timetablesProvider).value?.terms.take(openTermCount).toList() ?? const <Term>[];
    const title = '시간표 마법사';
    if (_error case final error?) {
      return BackScaffold(
        title: title,
        body: MessageView.error(
          error,
          title: '시간표 마법사를 열지 못했어요',
          onRetry: () {
            if (_term case final term?) {
              _load(term);
            } else {
              ref.invalidate(timetablesProvider);
              _open();
            }
          },
        ),
      );
    }
    final start = _start;
    if (start == null) return const BackScaffold(title: title, body: SkeletonForm());
    final result = _result;
    final plan = result == null || result.plans.isEmpty ? null : result.plans[_index];
    return BackScaffold(
      title: title,
      onBack: result == null ? null : () => setState(() => _result = null),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              key: ValueKey(result == null),
              controller: _scroll,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(AppSpace.s20),
              children: result == null ? _choose(context, terms, start) : _show(context, start, result, plan),
            ),
          ),
          if (result == null || plan != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s12, AppSpace.s20, AppSpace.s12),
              child: plan == null
                  ? AppButton(
                      label: _busy && !_reading ? '만들고 있어요' : '시간표 만들기',
                      onPressed: _busy || (_picked.isEmpty && !_fill) ? null : () => _run(_plan),
                    )
                  : AppButton(label: '이 시간표 저장하기', onPressed: _busy ? null : () => _save(plan)),
            ),
        ],
      ),
    );
  }

  List<Widget> _choose(BuildContext context, List<Term> terms, WizardStart start) {
    final textTheme = Theme.of(context).textTheme;
    final offers = _allOffers ? _offers : _offers.take(_firstSuggestions).toList();
    final found = _found?.where((it) => !_picked.any((row) => row.courseNumber == it.courseNumber)).take(8).toList();
    return [
      Semantics(header: true, child: Text(keepWords('어떤 시간표를 원해요?'), style: textTheme.headlineMedium)),
      const SizedBox(height: AppSpace.s16),
      Wrap(
        spacing: AppSpace.s8,
        runSpacing: AppSpace.s8,
        children: [
          for (final it in terms)
            AppChip(
              label: '${it.year}년 ${it.name}',
              selected: it == _term,
              onTap: _busy || it == _term ? null : () => _load(it),
            ),
        ],
      ),
      if (!start.scheduled) ...[
        const SizedBox(height: AppSpace.s12),
        Text(keepWords('아직 시간이 정해지지 않은 강의가 많아요. 학교가 시간을 올리면 이 학기 시간표를 만들 수 있어요.'), style: textTheme.bodyMedium),
      ],
      const SizedBox(height: AppSpace.s24),
      _wishField(start, '원하는 것을 편하게 적어 보세요', '금요일은 비우고 아침 수업은 싫어. 16학점 정도로 짜 줘'),
      const SizedBox(height: AppSpace.s24),
      WizardConditions(condition: _condition, notes: _notes, onChanged: _busy ? null : _change),
      const SizedBox(height: AppSpace.s32),
      Semantics(header: true, child: Text('넣을 과목 ${_picked.length}개', style: textTheme.titleLarge)),
      const SizedBox(height: AppSpace.s4),
      Text(
        keepWords(
          start.verified
              ? '학교 성적을 보고 아직 듣지 않은 필수과목을 골랐어요.'
              : start.known
              ? '수강편람에서 ${start.grade}학년이 듣는 필수과목을 골랐어요. 이미 들은 과목은 빼 주세요.'
              : '내 학과의 전공필수 과목을 골랐어요. 이미 들은 과목은 빼 주세요.',
        ),
        style: textTheme.bodyMedium,
      ),
      if (_picked.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
          child: Text('아래에서 듣고 싶은 과목을 넣어 보세요.', style: textTheme.bodyLarge),
        ),
      for (final it in _picked) _courseRow(context, it, '빼기', _drop),
      SwitchListTile.adaptive(
        contentPadding: EdgeInsets.zero,
        title: Text(keepWords('남는 학점은 추천 과목으로 채우기'), style: textTheme.bodyLarge),
        value: _fill,
        onChanged: (value) => setState(() => _fill = value),
      ),
      if (offers.isNotEmpty) ...[
        const SizedBox(height: AppSpace.s24),
        Semantics(header: true, child: Text('이번에 들으면 좋아요', style: textTheme.titleLarge)),
        for (final it in offers) _courseRow(context, it, '넣기', _pick),
        if (offers.length < _offers.length)
          Align(
            alignment: Alignment.centerLeft,
            child: AppLinkButton(
              label: '${_offers.length - offers.length}개 더 보기',
              onPressed: () => setState(() => _allOffers = true),
            ),
          ),
      ],
      const SizedBox(height: AppSpace.s24),
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: AppSpace.s8,
        children: [
          Expanded(
            child: AppTextField(
              label: '직접 더하기',
              hint: '과목 이름',
              controller: _query,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s4),
            child: LectureButton(label: '찾기', semanticsLabel: '과목 찾기', onPressed: _busy ? null : _search),
          ),
        ],
      ),
      if (found != null && found.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s14),
          child: Text(keepWords('맞는 과목을 찾지 못했어요. 다른 말로 찾아보세요.'), style: textTheme.bodyMedium),
        ),
      for (final it in found ?? const <WizardCourse>[]) _courseRow(context, it, '넣기', _pick),
    ];
  }

  List<Widget> _show(BuildContext context, WizardStart start, WizardPlans result, WizardPlan? plan) {
    final textTheme = Theme.of(context).textTheme;
    return [
      Semantics(
        header: true,
        liveRegion: true,
        child: Text(keepWords(plan?.title ?? '이 조건으로는 만들 수 없어요'), style: textTheme.headlineMedium),
      ),
      const SizedBox(height: AppSpace.s8),
      for (final line in plan == null ? result.problems : [plan.description])
        Text(keepWords(line), style: plan == null ? textTheme.bodyLarge : textTheme.bodyMedium),
      if (plan != null) ...[
        const SizedBox(height: AppSpace.s16),
        WizardResult(
          plan: plan,
          index: _index,
          total: result.plans.length,
          onMove: (index) => setState(() => _index = index),
        ),
      ],
      const SizedBox(height: AppSpace.s28),
      WizardConditions(condition: _condition, notes: _notes, onChanged: _busy ? null : _change),
      const SizedBox(height: AppSpace.s24),
      _wishField(start, '바꾸고 싶은 것을 적어 보세요', '수요일은 5시 전에 끝나게 해 줘'),
      const SizedBox(height: AppSpace.s16),
      Text(keepWords('결과는 참고용이에요. 수강신청 전에 졸업 요건을 학과 사무실에 확인해 주세요.'), style: textTheme.bodyMedium),
    ];
  }

  Widget _wishField(WizardStart start, String label, String hint) => WishField(
    label: label,
    hint: hint,
    price: start.price,
    controller: _wish,
    reading: _reading,
    onSubmit: _busy ? null : _readWish,
  );

  Widget _courseRow(BuildContext context, WizardCourse course, String action, ValueChanged<WizardCourse> onTap) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
      child: Row(
        spacing: AppSpace.s12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(keepWords(course.name), style: textTheme.bodyLarge),
                Text(keepWords('${creditText(course.credits)}학점 · ${course.reason}'), style: textTheme.bodyMedium),
              ],
            ),
          ),
          LectureButton(
            label: action,
            semanticsLabel: '${course.name} $action',
            onPressed: _busy
                ? null
                : () {
                    AppHaptics.light();
                    onTap(course);
                  },
          ),
        ],
      ),
    );
  }
}
