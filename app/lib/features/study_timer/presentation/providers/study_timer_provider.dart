import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../event/presentation/providers/server_clock.dart';
import '../../data/repositories/study_timer_repository.dart';
import '../../domain/entities/study_timer.dart';
import '../../study_timer_providers.dart';
import 'study_guard.dart';

/// 끝난 까닭: 직접 끝냄, 답이 없어 한도에서 끝남, 다른 앱을 써서 멈춤.
enum StudyEndReason { stopped, timedOut, left }

/// 방금 끝난 공부. 다른 앱을 써서 멈춘 것은 그날 다시 시작할 때까지 보인다.
typedef StudyEnded = ({int seconds, DateTime endedAt, StudyEndReason reason});

/// 타이머 화면이 보는 것. [status]가 없으면 받는 중이거나([failure]가 null) 받지 못했다.
/// [now]는 서버에 맞춘 지금이고, 도는 동안 초마다 바뀐다.
typedef StudyTimerView = ({StudyStatus? status, DateTime now, Object? failure, StudyEnded? ended});

const _askBefore = Duration(minutes: 10);

extension StudyTimerNow on StudyTimerView {
  StudyRunning? get running => status?.running;

  /// 이번에 흐른 시간.
  int get elapsedSeconds => running == null ? 0 : now.difference(running!.startedAt).inSeconds;

  int get todaySeconds => status == null ? 0 : todaySecondsAt(status!, now);

  /// 한도 10분 전부터 계속할지 묻는다.
  bool get isAsking => running != null && running!.limitAt.difference(now) <= _askBefore;
}

final studyTimerProvider = NotifierProvider.autoDispose<StudyTimerNotifier, StudyTimerView>(StudyTimerNotifier.new);

/// 공부 타이머. 시간은 서버가 세고 여기서는 받은 뒤로 흐른 만큼만 더해 보인다. 시작, 계속하기, 끝내기는 모두 [_send]를 지난다.
class StudyTimerNotifier extends Notifier<StudyTimerView> {
  StudyTimerRepository get _repository => ref.read(studyTimerRepositoryProvider);
  StudyGuard get _guard => ref.read(studyGuardProvider.notifier);

  ServerClock? _clock;
  int _turn = 0;
  bool _isShown = true;
  bool _isSending = false;
  late final _ticker = ServerTicker(onTick: _onTick, onDrift: refresh);

  @override
  StudyTimerView build() {
    ref.watch(sessionTokenProvider);
    final lifecycle = AppLifecycleListener(onHide: _onHide, onShow: _onShow);
    ref.onDispose(() {
      lifecycle.dispose();
      _ticker.stop();
    });
    // 앱을 나갔다 온 결과
    ref.listen(studyGuardProvider, (_, status) {
      if (status != null) _apply(status);
    });
    _clock = null;
    _turn++;
    unawaited(Future.microtask(refresh));
    return (status: null, now: DateTime.now(), failure: null, ended: null);
  }

  /// 상태를 다시 받는다. 보던 것이 있으면 실패해도 그대로 둔다.
  Future<void> refresh() async {
    final mine = ++_turn;
    try {
      final status = await _repository.getStatus();
      if (ref.mounted && mine == _turn) _show(status);
    } catch (error) {
      if (!ref.mounted || mine != _turn || state.status != null) return;
      state = (status: null, now: state.now, failure: error, ended: null);
    }
  }

  /// 받지 못한 화면에서 다시 받는다.
  void retry() {
    state = (status: null, now: state.now, failure: null, ended: null);
    refresh();
  }

  Future<void> start() => _send(() async {
    final status = await _repository.start();
    if (!ref.mounted) return;
    _guard.watch(status.running?.id);
    _show(status);
  });

  Future<void> keepGoing() => _send(() async {
    final running = state.running;
    if (running != null) _show(await _repository.keepGoing(running.id));
  });

  Future<void> stop() => _send(() async {
    final running = state.running;
    if (running == null) return;
    final session = await _repository.stop(running.id);
    if (!ref.mounted || state.running == null) return;
    _guard.settle();
    final endedAt = session.endedAt!;
    _finish((
      seconds: session.seconds,
      endedAt: endedAt,
      reason: session.hasLeft
          ? StudyEndReason.left
          : endedAt.isBefore(running.limitAt)
          ? StudyEndReason.stopped
          : StudyEndReason.timedOut,
    ));
  });

  /// 답이 올 때까지 한 번만 보낸다. 그사이 끝났거나 없어진 기록이면 화면도 그 상태로 바꾼다.
  Future<void> _send(Future<void> Function() request) async {
    if (_isSending) return;
    _isSending = true;
    try {
      // 앱을 나갔던 것을 먼저 알려야 차례가 뒤바뀌지 않는다
      await _guard.flush();
      if (!ref.mounted) return;
      await request();
    } on AppException catch (error) {
      if (!ref.mounted) return;
      final hasEnded = error.reason == 'STUDY_ENDED';
      if (hasEnded || error.statusCode == 404) await refresh();
      // 끝난 것은 화면이 알려 준다
      if (!hasEnded) rethrow;
    } finally {
      _isSending = false;
    }
  }

  void _show(StudyStatus status) {
    if (!ref.mounted) return;
    _guard.follow(status);
    _apply(status);
  }

  void _apply(StudyStatus status) {
    // 먼저 보낸 읽기의 답이 늦게 와서 덮지 않게 한다
    _turn++;
    _clock = ServerClock(status.now);
    final before = state.running, left = status.left;
    state = (
      status: status,
      now: status.now,
      failure: null,
      ended: status.running != null
          ? null
          : left != null
          ? (seconds: left.seconds, endedAt: left.endedAt, reason: StudyEndReason.left)
          : before != null && !before.limitAt.isAfter(status.now)
          ? _timedOut(before)
          : state.ended,
    );
    _tick();
  }

  static StudyEnded _timedOut(StudyRunning running) => (
    seconds: running.limitAt.difference(running.startedAt).inSeconds,
    endedAt: running.limitAt,
    reason: StudyEndReason.timedOut,
  );

  /// 끝난 모습을 먼저 보이고 오늘 합계를 다시 받는다.
  void _finish(StudyEnded ended) {
    _ticker.stop();
    final status = state.status!, end = ended.endedAt;
    state = (
      status: (now: end, running: null, todaySeconds: todaySecondsAt(status, end), today: status.today, left: null),
      now: state.now,
      failure: null,
      ended: ended,
    );
    refresh();
  }

  void _tick() {
    _ticker.stop();
    if (_isShown && state.running != null) _ticker.start(_clock!, opensAt: state.running!.limitAt);
  }

  void _onTick(DateTime now) {
    final running = state.running;
    if (running == null) return;
    if (!now.isBefore(running.limitAt)) return _finish(_timedOut(running));
    state = (status: state.status, now: now, failure: null, ended: null);
  }

  void _onHide() {
    _isShown = false;
    _ticker.stop();
  }

  void _onShow() {
    _isShown = true;
    _tick();
  }
}
