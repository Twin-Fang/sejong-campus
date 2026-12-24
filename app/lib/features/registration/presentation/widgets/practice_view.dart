import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/format.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../me/presentation/widgets/formats.dart';
import '../../../timetable/presentation/widgets/lecture_button.dart';
import '../../domain/registration.dart';
import 'practice_dialogs.dart';
import 'subject_row.dart';

/// 연습 한 판. 열리기를 기다렸다가 검색, 대기, 신청을 차례로 한다. 모든 과목이 신청되거나 마감되면 끝난다.
class PracticeView extends StatefulWidget {
  const PracticeView({super.key, required this.subjects, required this.onFinish, required this.onStop});

  final List<Subject> subjects;
  final ValueChanged<PracticeResult> onFinish;
  final VoidCallback onStop;

  @override
  State<PracticeView> createState() => _PracticeViewState();
}

class _PracticeViewState extends State<PracticeView> {
  final _watch = Stopwatch()..start();
  late final Timer _timer;
  bool _early = false;
  ({double at, int ahead, double seconds})? _search;
  List<Attempt> _attempts = const [];

  // 재조회해서 내역에 보이는 과목
  Set<String> _shown = const {};
  // 지금 서 있거나 마지막으로 선 줄. 검색할 때와 재조회할 때 선다
  ({double at, int ahead, double seconds})? _queue;
  double _refreshed = 0;

  // 열린 때부터의 초. 열리기 전에는 음수다
  double get _now => _watch.elapsedMilliseconds / 1000 - countdownSeconds;

  Set<String> get _taken => {
    for (final it in _attempts)
      if (it.outcome == Outcome.success) it.key,
  };

  bool get _settled => widget.subjects.every(
    (subject) => _attempts.any(
      (it) => it.key == subject.lecture.key && (it.outcome == Outcome.success || it.outcome == Outcome.full),
    ),
  );

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _pressSearch() {
    final at = _now;
    setState(() {
      _early = at < 0;
      if (_early) return;
      final (:ahead, :seconds) = queueAt(at);
      _queue = _search = (at: at, ahead: ahead, seconds: seconds);
    });
  }

  // 재조회하면 처음과 같은 시간만큼 접속대기를 다시 한다. 올클의 연습과 같다
  Future<void> _refresh() async {
    final (at: _, :ahead, :seconds) = _search!;
    setState(() => _queue = (at: _now, ahead: ahead, seconds: seconds));
    await Future<void>.delayed(Duration(milliseconds: (seconds * 1000).ceil()));
    if (!mounted) return;
    setState(() {
      _refreshed += seconds;
      _shown = _taken;
    });
  }

  Future<void> _apply(Subject subject) async {
    final startedAt = _now;
    final matched = await showCodeDialog(context);
    if (matched == null || !mounted) return;
    if (!await showApplyDialog(context, subject.lecture.name) || !mounted) return;
    final at = _now;
    final outcome = judge(subject, at, codeMatched: matched, attempts: _attempts);
    outcome == Outcome.success ? AppHaptics.success() : AppHaptics.error();
    setState(
      () => _attempts = [..._attempts, (key: subject.lecture.key, outcome: outcome, startedAt: startedAt, endedAt: at)],
    );
    // 재조회를 취소하면 바로 이어 가지만 내역에는 보이지 않는다
    final refresh = await showOutcomeDialog(context, outcome);
    if (!mounted) return;
    if (refresh) await _refresh();
    if (!mounted || !_settled) return;
    final search = _search!;
    widget.onFinish((
      searchedAt: search.at,
      waited: search.seconds,
      refreshed: _refreshed,
      finishedAt: _now,
      attempts: _attempts,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final now = _now;
    final queue = _queue;
    return ListView(
      padding: const EdgeInsets.all(AppSpace.s20),
      children: [
        const Align(alignment: Alignment.centerLeft, child: PracticeBadge('연습 중 · 학교에는 신청되지 않아요')),
        const SizedBox(height: AppSpace.s8),
        Text(
          clockText(now),
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
        if (queue == null)
          ..._beforeSearch(context)
        else if (now < queue.at + queue.seconds)
          _WaitBox(
            title: '서비스 접속대기 중입니다',
            lines: [
              '예상대기시간 ${max(1, (queue.at + queue.seconds - now).ceil())}초',
              '앞에 ${commaText(max(0, (queue.ahead * (1 - (now - queue.at) / queue.seconds)).round()))}명이 있어요',
            ],
          )
        else
          ..._subjects(context),
        const SizedBox(height: AppSpace.s16),
        Align(
          alignment: Alignment.centerLeft,
          child: AppLinkButton(label: '그만하기', onPressed: widget.onStop),
        ),
      ],
    );
  }

  List<Widget> _beforeSearch(BuildContext context) => [
    const SizedBox(height: AppSpace.s8),
    Text(
      keepWords(_early && _now < 0 ? '아직 수강신청 기간이 아니에요. 열린 뒤에 다시 눌러 주세요.' : '10:00:00이 되면 바로 검색을 누르세요.'),
      style: Theme.of(context).textTheme.bodyMedium,
    ),
    const SizedBox(height: AppSpace.s24),
    AppButton(label: '검색', onPressed: _pressSearch),
  ];

  List<Widget> _subjects(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    final shown = [
      for (final subject in widget.subjects)
        if (_shown.contains(subject.lecture.key)) subject.lecture,
    ];
    final credits = shown.fold<num>(0, (sum, lecture) => sum + lecture.credits);
    return [
      const SizedBox(height: AppSpace.s24),
      Text('수강 대상 교과목', style: textTheme.titleLarge),
      for (final (index, subject) in widget.subjects.indexed) ...[
        if (index > 0) const Divider(),
        SubjectRow(
          lecture: subject.lecture,
          trailing: _attempts.any((it) => it.key == subject.lecture.key && it.outcome == Outcome.full)
              ? OutcomeLabel('마감', color: colors.fgMuted)
              : LectureButton(
                  label: '신청',
                  semanticsLabel: '${subject.lecture.name} 신청',
                  onPressed: () => _apply(subject),
                ),
        ),
      ],
      const SizedBox(height: AppSpace.s24),
      Row(
        children: [
          Expanded(child: Text('수강신청 내역', style: textTheme.titleLarge)),
          Text(
            '${shown.length}과목 ${creditText(credits)}학점',
            style: textTheme.bodyLarge?.copyWith(color: colors.fgBrand),
          ),
        ],
      ),
      const SizedBox(height: AppSpace.s8),
      if (shown.isEmpty) Text('신청한 과목이 여기에 보여요.', style: textTheme.bodyMedium),
      for (final lecture in shown)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s6),
          child: Text(lecture.name, style: textTheme.bodyLarge),
        ),
      if (_taken.length > _shown.length) ...[
        const SizedBox(height: AppSpace.s8),
        Row(
          spacing: AppSpace.s12,
          children: [
            Expanded(child: Text(keepWords('모두 신청한 뒤에 재조회하면 내역을 확인할 수 있어요.'), style: textTheme.bodyMedium)),
            LectureButton(label: '재조회', semanticsLabel: '수강신청 내역 재조회', onPressed: _refresh),
          ],
        ),
      ],
    ];
  }
}

/// 기다리는 동안 과목 목록 자리에 보인다.
class _WaitBox extends StatelessWidget {
  const _WaitBox({required this.title, required this.lines});

  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.only(top: AppSpace.s24),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s28),
      decoration: BoxDecoration(color: colors.bgNeutralWeak, borderRadius: BorderRadius.circular(AppRadius.r4)),
      child: Column(
        spacing: AppSpace.s10,
        children: [
          Text(keepWords(title), textAlign: TextAlign.center, style: textTheme.titleLarge),
          for (final line in lines) Text(line, textAlign: TextAlign.center, style: textTheme.bodyLarge),
        ],
      ),
    );
  }
}

/// 연습 화면임을 알리는 표시.
class PracticeBadge extends StatelessWidget {
  const PracticeBadge(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: ShapeDecoration(color: colors.bgBrandWeak, shape: const StadiumBorder()),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: AppSpace.s6),
        child: Text(label, style: Theme.of(context).textTheme.labelSmall?.copyWith(color: colors.fgBrand)),
      ),
    );
  }
}
