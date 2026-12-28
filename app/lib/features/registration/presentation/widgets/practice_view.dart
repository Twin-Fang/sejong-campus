import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/widgets/edge_swipe_back.dart';
import '../../../me/presentation/widgets/formats.dart';
import '../../../timetable/domain/entities/timetable.dart';
import '../../domain/registration.dart';
import 'lecture_table.dart';
import 'practice_dialogs.dart';
import 'school_colors.dart';
import 'school_parts.dart';
import 'search_box.dart';

/// 학교 화면처럼 아무 일도 하지 않고 30분이 지나면 끝나는 시간. 일을 처리할 때마다 처음으로 돌아간다.
const _sessionSeconds = 30 * 60;

/// 지금 떠 있는 창.
sealed class _Open {
  const _Open();
}

class _OpenCode extends _Open {
  const _OpenCode(this.subject, this.startedAt, [this.code]);

  final Subject subject;
  final double startedAt;
  final String? code;
}

class _OpenMessage extends _Open {
  const _OpenMessage(this.size, this.text, this.onConfirm, [this.onCancel]);

  final MessageSize size;
  final String text;
  final VoidCallback onConfirm;
  final VoidCallback? onCancel;
}

class _OpenSeats extends _Open {
  const _OpenSeats(this.lecture, [this.seats]);

  final Lecture lecture;
  final ({int enrolled, int left})? seats;
}

/// 연습 한 판. 학교의 수강신청 화면과 같은 모양과 순서로 검색, 접속대기, 신청, 재조회, 삭제를 한다.
class PracticeView extends StatefulWidget {
  const PracticeView({
    super.key,
    required this.subjects,
    required this.term,
    required this.studentName,
    required this.onFinish,
    required this.onStop,
  });

  final List<Subject> subjects;
  final Term term;

  /// 아직 받지 못했으면 null이고 이름 자리를 비워 둔다.
  final String? studentName;
  final ValueChanged<PracticeResult> onFinish;
  final VoidCallback onStop;

  @override
  State<PracticeView> createState() => _PracticeViewState();
}

class _PracticeViewState extends State<PracticeView> {
  final _watch = Stopwatch()..start();
  final _scroll = ScrollController();
  late final Timer _timer;

  // 접속대기나 처리중이 끝나면 다음 일을 한다. 한 번에 하나만 있다
  Timer? _step;
  bool _processing = false;
  bool _queued = false;
  bool _searched = false;
  bool _kindsOpen = false;
  ({double at, int ahead, double seconds})? _search;
  double _sessionStart = -countdownSeconds.toDouble();
  _Open? _open;
  List<Attempt> _attempts = const [];
  double? _finishedAt;

  // 재조회해서 수강신청내역에 보이는 과목
  Set<String> _shown = const {};
  String? _focusedTarget, _focusedTaken;

  // 열린 때부터의 초. 열리기 전에는 음수다
  double get _now => _watch.elapsedMilliseconds / 1000 - countdownSeconds;

  List<Lecture> _lectures({required bool shown}) => [
    if (_searched)
      for (final subject in widget.subjects)
        if (_shown.contains(subject.lecture.key) == shown) subject.lecture,
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    _step?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  void _process(int milliseconds, VoidCallback next) {
    _step?.cancel();
    setState(() {
      _processing = true;
      _sessionStart = _now;
    });
    _step = Timer(Duration(milliseconds: milliseconds), () {
      setState(() => _processing = false);
      next();
    });
  }

  void _show(_Open? open) => setState(() => _open = open);

  void _close() {
    _step?.cancel();
    setState(() {
      _processing = false;
      _open = null;
    });
  }

  void _back() {
    if (_queued) return _stopQueue();
    if (_kindsOpen) return setState(() => _kindsOpen = false);
    switch (_open) {
      case null:
        widget.onStop();
      case _OpenMessage(:final onConfirm, :final onCancel):
        if (!_processing) (onCancel ?? onConfirm)();
      case _OpenCode() || _OpenSeats():
        _close();
    }
  }

  void _pressSearch() {
    final at = _now;
    if (at < 0) return _show(_OpenMessage(MessageSize.alert, earlyMessage, _close));
    if (_searched) return _process(500, _reload);
    final (:ahead, :seconds) = queueAt(at);
    setState(() {
      _search = (at: at, ahead: ahead, seconds: seconds);
      _queued = true;
    });
    _step = Timer(Duration(milliseconds: (seconds * 1000).ceil()), () {
      setState(() => _queued = false);
      _process(700, () {
        _searched = true;
        _reload();
      });
    });
  }

  void _stopQueue() {
    _step?.cancel();
    setState(() => _queued = false);
  }

  void _reload() => setState(() {
    _shown = takenKeys(_attempts);
    _focusedTarget = _lectures(shown: false).firstOrNull?.key;
    _focusedTaken = _lectures(shown: true).firstOrNull?.key;
  });

  void _pressApply(Lecture lecture) {
    _focusedTarget = lecture.key;
    _makeCode(widget.subjects.firstWhere((it) => it.lecture.key == lecture.key), _now);
  }

  void _makeCode(Subject subject, double startedAt) {
    _show(_OpenCode(subject, startedAt));
    _process(500, () => _show(_OpenCode(subject, startedAt, newCode())));
  }

  void _submitCode(_OpenCode open, String typed) {
    if (_processing) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final name = open.subject.lecture.name;
    _process(
      400,
      () =>
          _show(_OpenMessage(MessageSize.confirm, applyMessage(name), () => _apply(open, typed == open.code), _close)),
    );
  }

  void _apply(_OpenCode open, bool codeMatched) {
    final at = _now;
    _process(500, () {
      final subject = open.subject;
      final outcome = judge(subject, at, codeMatched: codeMatched, attempts: _attempts);
      outcome == Outcome.success ? AppHaptics.success() : AppHaptics.error();
      _setAttempts([
        ..._attempts,
        (key: subject.lecture.key, outcome: outcome, startedAt: open.startedAt, endedAt: at, dropped: false),
      ], at);
      final message = outcomeMessages[outcome]!;
      _show(
        outcome == Outcome.success
            ? _OpenMessage(MessageSize.done, message, () {
                _close();
                _process(600, _reload);
              }, _close)
            : _OpenMessage(MessageSize.alert, message, _close),
      );
    });
  }

  void _pressDelete(Lecture lecture) {
    _focusedTaken = lecture.key;
    _show(
      _OpenMessage(
        MessageSize.confirm,
        deleteMessage(lecture.name),
        () => _process(500, () {
          _setAttempts(dropTaken(_attempts, lecture.key), _now);
          _close();
          _reload();
        }),
        _close,
      ),
    );
  }

  void _pressSeats(Lecture lecture, {required bool taken}) {
    taken ? _focusedTaken = lecture.key : _focusedTarget = lecture.key;
    _show(_OpenSeats(lecture));
    final subject = widget.subjects.firstWhere((it) => it.lecture.key == lecture.key);
    _process(500, () => _show(_OpenSeats(lecture, seatsAt(subject, _now))));
  }

  void _setAttempts(List<Attempt> attempts, double at) {
    _attempts = attempts;
    _finishedAt = isSettled(widget.subjects, attempts) ? _finishedAt ?? at : null;
  }

  void _pressResult() {
    final search = _search!;
    widget.onFinish((searchedAt: search.at, waited: search.seconds, finishedAt: _finishedAt!, attempts: _attempts));
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _back();
    },
    child: AnnotatedRegion(
      // 맨 위의 띠가 어두워 상태 표시줄의 글자를 희게 한다
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarBrightness: Brightness.dark,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: SchoolColors.background,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
      child: EdgeSwipeBack(
        child: Scaffold(
          backgroundColor: SchoolColors.background,
          body: Column(
            children: [
              ColoredBox(
                color: SchoolColors.strip,
                child: SafeArea(bottom: false, child: _strip(context)),
              ),
              Expanded(
                // 창이 뜨면 뒤의 화면만 읽지 않고 띠의 그만하기는 그대로 읽는다
                child: Semantics(container: true, explicitChildNodes: true, child: _school(context)),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _strip(BuildContext context) {
    final narrow = isNarrow(context);
    final style = schoolText.copyWith(fontSize: narrow ? 12 : 13, color: SchoolColors.background);
    Widget link(String label, VoidCallback onTap) => Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 36),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: SchoolColors.background)),
              ),
              child: Text(label, style: style),
            ),
          ),
        ),
      ),
    );
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: narrow ? 8 : 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        spacing: narrow ? 6 : 10,
        children: [
          Flexible(child: Text(keepWords('학교에는 신청되지 않아요'), style: style.copyWith(letterSpacing: 0))),
          Text(
            clockText(_now),
            style: style.copyWith(
              fontSize: narrow ? 14 : 16,
              letterSpacing: 0,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Row(
            spacing: narrow ? 9 : 14,
            children: [if (_finishedAt != null) link('결과 보기', _pressResult), link('그만하기', widget.onStop)],
          ),
        ],
      ),
    );
  }

  Widget _school(BuildContext context) {
    final open = _open;
    final search = _search;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          ignoring: _processing,
          child: SingleChildScrollView(
            controller: _scroll,
            padding: EdgeInsets.only(bottom: bottom),
            child: _page(),
          ),
        ),
        ListenableBuilder(
          listenable: _scroll,
          builder: (_, child) => _scroll.hasClients && _scroll.offset >= 200 ? child! : const SizedBox(),
          child: Align(
            alignment: Alignment.bottomRight,
            child: Padding(
              padding: EdgeInsets.fromLTRB(0, 0, 14, 14 + bottom),
              child: Semantics(
                button: true,
                label: '맨 위로',
                child: GestureDetector(
                  onTap: () => _scroll.jumpTo(0),
                  child: Container(
                    width: 46,
                    height: 46,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: SchoolColors.toTop, shape: BoxShape.circle),
                    child: SchoolIcon.toTop.draw(16, SchoolColors.background),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (_queued || open != null)
          ModalBarrier(dismissible: false, color: _queued ? SchoolColors.queueMask : SchoolColors.dialogMask),
        if (_queued && search != null)
          QueueDialog(
            ahead: search.ahead,
            seconds: search.seconds,
            progress: ((_now - search.at) / search.seconds).clamp(0, 1),
            onStop: _stopQueue,
          ),
        ?switch (open) {
          null => null,
          _OpenCode(:final subject, :final startedAt, :final code) => CodeDialog(
            code: code,
            onRegenerate: () => _makeCode(subject, startedAt),
            onSubmit: (typed) => _submitCode(open, typed),
            onClose: _close,
          ),
          _OpenMessage(:final size, :final text, :final onConfirm, :final onCancel) => IgnorePointer(
            ignoring: _processing,
            child: MessageDialog(size: size, text: text, onConfirm: onConfirm, onCancel: onCancel),
          ),
          _OpenSeats(:final lecture, :final seats) => SeatsDialog(
            lecture: lecture,
            term: widget.term,
            seats: seats,
            onClose: _close,
          ),
        },
        if (_processing) const IgnorePointer(child: Center(child: ProcessingBox())),
      ],
    );
  }

  Widget _page() {
    final targets = _lectures(shown: false), taken = _lectures(shown: true);
    final credits = taken.fold<num>(0, (sum, lecture) => sum + lecture.credits);
    final small = schoolText.copyWith(fontSize: 12.5);
    final red = small.copyWith(color: SchoolColors.warning);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SchoolHead(
          studentName: widget.studentName,
          left: (_sessionSeconds - (_now - _sessionStart).floor()).clamp(0, _sessionSeconds),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '수강신청',
                style: schoolText.copyWith(
                  fontSize: 19,
                  height: 21 / 19,
                  fontWeight: FontWeight.w700,
                  color: SchoolColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              SearchBox(
                term: widget.term,
                kindsOpen: _kindsOpen,
                onKinds: (open) => setState(() => _kindsOpen = open),
                onSearch: _pressSearch,
              ),
              _TableTitle('수강대상교과목', count: targets.length),
              LectureTable(
                lectures: targets,
                focusedKey: _focusedTarget,
                actionLabel: '신청',
                onFocus: (lecture) => setState(() => _focusedTarget = lecture.key),
                onSeats: (lecture) => _pressSeats(lecture, taken: false),
                onAction: _pressApply,
              ),
              _TableTitle('수강신청내역', count: taken.length),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          Text('수강가능학점 : $maxCredits', style: small),
                          Text('신청과목수 : ${taken.length}', style: red),
                          Text('신청학점 : ${creditText(credits)}', style: red),
                        ],
                      ),
                    ),
                    SchoolButton('재조회', width: 76, onPressed: _searched ? () => _process(600, _reload) : null),
                  ],
                ),
              ),
              LectureTable(
                lectures: taken,
                focusedKey: _focusedTaken,
                actionLabel: '삭제',
                onFocus: (lecture) => setState(() => _focusedTaken = lecture.key),
                onSeats: (lecture) => _pressSeats(lecture, taken: true),
                onAction: _pressDelete,
              ),
              const SizedBox(height: 12),
              Text(
                keepWords(
                  '※ 수강신청한 과목을 매매 또는 교환하는 행위는 본교 교육이념과 목표에도 어긋날 뿐만 아니라 학칙에 의해서도 처벌받을 수 있습니다. '
                  '따라서 수강신청 매매나 거래를 하지 마시기 바랍니다.',
                ),
                style: schoolText.copyWith(
                  fontSize: 12,
                  height: 1.5,
                  letterSpacing: 0,
                  fontWeight: FontWeight.w600,
                  color: SchoolColors.warning,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 학교 화면의 머리줄과 메뉴 줄.
class _SchoolHead extends StatelessWidget {
  const _SchoolHead({required this.studentName, required this.left});

  final String? studentName;
  final int left;

  @override
  Widget build(BuildContext context) {
    final muted = schoolText.copyWith(color: SchoolColors.mutedText);
    String two(int value) => '$value'.padLeft(2, '0');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          constraints: const BoxConstraints(minHeight: 49),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: const BoxDecoration(
            border: Border(
              top: BorderSide(color: SchoolColors.headRed, width: 5),
              bottom: BorderSide(color: SchoolColors.line),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            spacing: 10,
            children: [
              Text(
                '수강신청 연습',
                style: schoolText.copyWith(fontSize: 18, fontWeight: FontWeight.w700, color: SchoolColors.headNavy),
              ),
              Flexible(
                child: Text.rich(
                  TextSpan(
                    children: [
                      if (studentName case final name?) ...[
                        TextSpan(
                          text: name,
                          style: const TextStyle(fontWeight: FontWeight.w700, color: SchoolColors.ink),
                        ),
                        const TextSpan(text: '님'),
                      ],
                      TextSpan(text: '[00:${two(left ~/ 60)}:${two(left % 60)}]'),
                    ],
                  ),
                  textAlign: TextAlign.end,
                  style: muted,
                ),
              ),
            ],
          ),
        ),
        Container(
          constraints: const BoxConstraints(minHeight: 36),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: const BoxDecoration(gradient: SchoolColors.headGradient),
          child: Row(
            spacing: 18,
            children: [
              Expanded(
                child: Text(
                  '학부생학사정보',
                  style: schoolText.copyWith(fontSize: 14, fontWeight: FontWeight.w700, color: SchoolColors.background),
                ),
              ),
              SchoolIcon.star.draw(16, SchoolColors.background),
              SchoolIcon.search.draw(14, SchoolColors.background),
            ],
          ),
        ),
      ],
    );
  }
}

class _TableTitle extends StatelessWidget {
  const _TableTitle(this.title, {required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 26),
    margin: const EdgeInsets.only(top: 12, bottom: 6),
    child: Row(
      children: [
        Expanded(
          child: BarLabel(title, style: schoolText.copyWith(fontSize: 14.5, fontWeight: FontWeight.w700)),
        ),
        Text.rich(
          TextSpan(
            text: '총 ',
            children: [
              TextSpan(
                text: '$count',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const TextSpan(text: ' 건'),
            ],
          ),
          style: schoolText.copyWith(fontSize: 12.5),
        ),
      ],
    ),
  );
}
