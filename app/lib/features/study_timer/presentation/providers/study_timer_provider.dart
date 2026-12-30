import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../event/presentation/providers/server_clock.dart';
import '../../data/repositories/study_timer_repository.dart';
import '../../domain/entities/study_timer.dart';
import '../../study_timer_providers.dart';

/// 방금 끝난 공부. [isTimedOut]이면 답이 없어 한도에서 끝났다.
typedef StudyEnded = ({int seconds, DateTime endedAt, bool isTimedOut});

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

  Future<void> start() => _send(() async => _show(await _repository.start()));

  Future<void> keepGoing() => _send(() async {
    final running = state.running;
    if (running != null) _show(await _repository.keepGoing(running.id));
  });

  Future<void> stop() => _send(() async {
    final running = state.running;
    if (running == null) return;
    final session = await _repository.stop(running.id);
    if (!ref.mounted || state.running == null) return;
    final endedAt = session.endedAt!;
    _finish((seconds: session.seconds, endedAt: endedAt, isTimedOut: !endedAt.isBefore(running.limitAt)));
  });

  /// 답이 올 때까지 한 번만 보낸다. 그사이 끝났거나 없어진 기록이면 화면도 그 상태로 바꾼다.
  Future<void> _send(Future<void> Function() request) async {
    if (_isSending) return;
    _isSending = true;
    try {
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
    // 먼저 보낸 읽기의 답이 늦게 와서 덮지 않게 한다
    _turn++;
    _clock = ServerClock(status.now);
    final before = state.running;
    state = (
      status: status,
      now: status.now,
      failure: null,
      ended: status.running != null
          ? null
          : before != null && !before.limitAt.isAfter(status.now)
          ? _timedOut(before)
          : state.ended,
    );
    _tick();
  }

  static StudyEnded _timedOut(StudyRunning running) =>
      (seconds: running.limitAt.difference(running.startedAt).inSeconds, endedAt: running.limitAt, isTimedOut: true);

  /// 끝난 모습을 먼저 보이고 오늘 합계를 다시 받는다.
  void _finish(StudyEnded ended) {
    _ticker.stop();
    final status = state.status!, end = ended.endedAt;
    state = (
      status: (now: end, running: null, todaySeconds: todaySecondsAt(status, end), today: status.today),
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
