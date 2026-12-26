import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/dio_provider.dart';
import '../../domain/entities/event.dart';
import '../../domain/repositories/event_repository.dart';
import '../../event_providers.dart';
import 'server_clock.dart';

const _resyncGap = Duration(seconds: 5);
const _revisitGap = Duration(seconds: 10);
const _resultSpread = Duration(seconds: 20);
const _resultAgain = Duration(minutes: 1);
const _recheckFrom = Duration(minutes: 30);
const _recheckTo = Duration(minutes: 2);

const _tries = 6;
// 서버가 두 대면 시계가 조금 다를 수 있다
const _earlySeconds = .3;

final _random = Random();

Duration _part(Duration whole) => whole * _random.nextDouble();

/// 행사 화면이 보는 것. [event]가 없으면 받는 중이거나([failure]가 null) 받지 못했다.
/// [now]는 서버에 맞춘 지금이고, [problem]은 신청하지 못한 까닭이다.
typedef EventView = ({CampusEvent? event, DateTime now, Object? failure, bool isApplying, String? problem});

final eventProvider = NotifierProvider.autoDispose.family<EventNotifier, EventView, String>(EventNotifier.new);

/// 행사 하나와 내 신청. 서버에는 화면을 열 때와 누를 때만 묻는다. 결과가 바뀔 수 있는 때(다시 볼 때, 추첨 결과가 나오는 때)에만
/// 한 번씩 더 읽는다.
class EventNotifier extends Notifier<EventView> {
  EventNotifier(this._id);

  final String _id;

  EventRepository get _repository => ref.read(eventRepositoryProvider);

  ServerClock? _clock;
  int _turn = 0;
  bool _isShown = true;
  Stopwatch? _sinceResync;
  Timer? _tick, _result, _recheck;

  @override
  EventView build() {
    ref.watch(sessionTokenProvider);
    final lifecycle = AppLifecycleListener(onHide: _onHide, onShow: _onShow);
    ref.onDispose(() {
      lifecycle.dispose();
      _stopTimers();
    });
    _clock = null;
    _turn++;
    unawaited(Future.microtask(refresh));
    return (event: null, now: DateTime.now(), failure: null, isApplying: false, problem: null);
  }

  /// 행사를 다시 읽는다. 보던 것이 있으면 실패해도 그대로 둔다.
  Future<void> refresh() async {
    final mine = ++_turn;
    try {
      final event = await _repository.getEvent(_id);
      if (!ref.mounted || mine != _turn) return;
      _clock = ServerClock(event.serverTime);
      _show(event);
    } catch (error) {
      if (ref.mounted && mine == _turn && state.event == null) _set(failure: error);
    }
  }

  /// 받지 못한 화면에서 다시 받는다.
  void retry() {
    _set(failure: null);
    refresh();
  }

  void _show(CampusEvent event) {
    state = (event: event, now: _clock!.now, failure: null, isApplying: state.isApplying, problem: state.problem);
    if (_isShown) _startTimers();
  }

  void _set({Object? failure, bool? isApplying, String? problem}) => state = (
    event: state.event,
    now: state.now,
    failure: failure,
    isApplying: isApplying ?? state.isApplying,
    problem: problem,
  );

  void _stopTimers() {
    for (final timer in [_tick, _result, _recheck]) {
      timer?.cancel();
    }
  }

  void _startTimers() {
    _stopTimers();
    _onTick();
    final event = state.event!, entry = event.entry, now = _clock!.now;
    if (entry?.state == EntryState.applied) {
      if (event.resultAt case final resultAt?) {
        // 모두 같은 순간에 묻지 않게 흩는다
        final left = resultAt.difference(now);
        _result = Timer((left.isNegative ? _resultAgain : left) + _part(_resultSpread), refresh);
      }
    }
    // 서버는 신청할 수 있는지 확인한 것을 한 시간만 기억한다. 일찍 열어 둔 화면은 여는 순간에 몰리지 않게 그 전에 흩어져 한 번 더 확인한다
    if (entry == null) {
      final left = event.summary.times.opensAt.difference(now) - _recheckFrom;
      if (left > Duration.zero) _recheck = Timer(left + _part(_recheckFrom - _recheckTo), refresh);
    }
  }

  /// 초가 바뀔 때와 여는 때에 맞춰 다시 그린다.
  void _onTick() {
    final clock = _clock!, event = state.event!;
    if (clock.hasDrifted && (_sinceResync == null || _sinceResync!.elapsed > _resyncGap)) {
      _sinceResync = Stopwatch()..start();
      refresh();
    }
    final now = clock.now;
    state = (event: event, now: now, failure: state.failure, isApplying: state.isApplying, problem: state.problem);
    const second = Duration.microsecondsPerSecond;
    final toSecond = Duration(microseconds: second - now.microsecondsSinceEpoch % second);
    final toOpen = event.summary.times.opensAt.difference(now);
    // 타이머는 1밀리초보다 작은 값을 버려, 조금 일찍 울리지 않게 하나를 더한다
    _tick = Timer(
      (toOpen > Duration.zero && toOpen < toSecond ? toOpen : toSecond) + const Duration(milliseconds: 1),
      _onTick,
    );
  }

  void _onHide() {
    _isShown = false;
    _stopTimers();
  }

  void _onShow() {
    _isShown = true;
    final clock = _clock;
    if (clock == null || state.event == null) return;
    _startTimers();
    const changing = {EntryState.applied, EntryState.waiting, EntryState.won};
    if (changing.contains(state.event!.entry?.state) && clock.age > _revisitGap) refresh();
  }

  /// 신청한다. 여러 번 눌러도 답이 올 때까지 한 번만 보낸다. 신청했으면 true다.
  Future<bool> apply() async {
    if (state.isApplying || state.event == null) return false;
    _set(isApplying: true);
    try {
      final result = await _applyWithRetry();
      if (!ref.mounted) return false;
      final entryState = result.state;
      // 신청이 몰리는 때라 행사를 다시 읽지 않고 받은 답으로 그린다. 전에 신청한 사람이면 그사이 바뀌었을 수 있어 다시 읽는다
      if (entryState == null) {
        await refresh();
        if (!ref.mounted) return false;
      } else {
        _turn++;
        final event = state.event!;
        _show(
          event.withEntry((
            state: entryState,
            number: result.number,
            waitingOrder: result.waitingOrder,
            receiveBy: entryState == EntryState.won ? event.receiveBy : null,
            receivedAt: null,
          )),
        );
      }
      _set(isApplying: false);
      return true;
    } catch (error) {
      if (!ref.mounted) return false;
      _set(isApplying: false, problem: errorMessageOf(error));
      // 그사이 마감하거나 취소한 행사면 화면도 그 상태로 바꾼다
      if (error is AppException && (error.statusCode ?? 500) < 429) await refresh();
      return false;
    }
  }

  /// 몰려서 거절되거나 접속이 끊기면 조금씩 어긋나게 몇 번 다시 보낸다.
  Future<EntryResult> _applyWithRetry() async {
    var check = false;
    for (var tries = 1; ; tries++) {
      try {
        if (check) await _repository.getEvent(_id);
        check = false;
        return await _repository.apply(_id);
      } on AppException catch (error) {
        final delay = _retryDelay(error);
        if (delay == null || tries == _tries || !ref.mounted) rethrow;
        check |= error.reason == 'ENTRY_CHECK_REQUIRED';
        if (delay > 0) {
          await Future<void>.delayed(
            Duration(milliseconds: ((delay + _random.nextDouble() * delay * tries) * 1000).round()),
          );
        }
      }
    }
  }

  /// 몇 초 뒤에 다시 보낼지. 다시 보내도 달라지지 않는 거절이면 null이다.
  double? _retryDelay(AppException error) {
    if (error.reason == 'ENTRY_CHECK_REQUIRED') return 0;
    if (error.reason == 'ENTRY_NOT_OPEN') return _earlySeconds;
    final status = error.statusCode;
    // 접속이 끊겼거나 앞단(프록시)이 낸 오류에는 Retry-After가 없다. 그때는 서버가 쓰는 값만큼 기다린다
    if (status != null && status != 429 && status < 500) return null;
    return (error.retryAfter ?? (error.reason == 'ENTRY_TOO_FAST' ? 10 : 1)).toDouble();
  }
}

final _eventPath = RegExp(r'^/events/([^/?]+)$');

/// 보고 있는 행사의 알림이 앱을 켠 채로 왔으면 그 화면을 다시 읽는다. 여는 알림은 신청하기 전이라 다시 읽지 않는다.
void refreshOpenEvent(ProviderContainer container, Object? path) {
  final id = _eventPath.firstMatch('$path')?.group(1);
  if (id == null || !container.exists(eventProvider(id))) return;
  if (container.read(eventProvider(id)).event?.entry != null) container.read(eventProvider(id).notifier).refresh();
}
