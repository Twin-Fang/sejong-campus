import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/new_id.dart';
import '../../../event/presentation/providers/server_clock.dart';
import '../../data/repositories/quiz_repository.dart';
import '../../domain/entities/quiz.dart';
import '../../quiz_providers.dart';

const _pulseGap = Duration(seconds: 1);
const _pulseLimit = Duration(seconds: 3);
const _againGap = Duration(milliseconds: 250);

/// 이만큼 이어서 답을 받지 못하면 끊겼다고 알린다.
const _lostAfter = 3;

/// 서버가 끊긴 방장을 기다리는 시간.
const _hostWait = Duration(minutes: 3);

/// 방 화면이 보는 것. [room]이 없으면 받는 중이거나([failure]가 null) 받지 못했다.
class QuizRoomView {
  const QuizRoomView({
    this.room,
    this.failure,
    this.playerCount = 0,
    this.answeredCount = 0,
    this.hostDeadline,
    this.lostUntil,
  });

  final QuizRoom? room;
  final Object? failure;

  /// 답을 낸 수는 방이 바뀌지 않아도 늘어나 따로 둔다.
  final int playerCount;
  final int answeredCount;

  /// 방장이 끊겼으면 있다.
  final DateTime? hostDeadline;

  /// 내 연결이 끊겼으면 있다. 방장이면 이때까지 이어야 한다.
  final DateTime? lostUntil;

  /// 닫혔거나 사라진 방.
  bool get isGone =>
      room?.phase == QuizPhase.closed ||
      switch (failure) {
        AppException(:final statusCode) => statusCode == 400 || statusCode == 404,
        _ => false,
      };

  QuizRoomView _with({Object? failure, DateTime? lostUntil}) => QuizRoomView(
    room: room,
    failure: failure ?? this.failure,
    playerCount: playerCount,
    answeredCount: answeredCount,
    hostDeadline: hostDeadline,
    lostUntil: lostUntil ?? this.lostUntil,
  );
}

final quizRoomProvider = NotifierProvider.autoDispose.family<QuizRoomNotifier, QuizRoomView, String>(
  QuizRoomNotifier.new,
);

/// 함께 푸는 방 하나. 1초마다 방이 바뀌었는지만 묻고 바뀌었을 때만 새로 받는다. 문제가 시작하고 끝나는 때에는 묻지 않고 바로 받는다.
/// 방장의 화면이 묻는 것은 방장이 보고 있다는 신호이기도 하다.
class QuizRoomNotifier extends Notifier<QuizRoomView> {
  QuizRoomNotifier(this._id);

  final String _id;
  final _watcherId = newId();

  QuizRepository get _repository => ref.read(quizRepositoryProvider);

  ServerClock? _clock;

  /// 마지막으로 답을 받은 때(서버 시각).
  DateTime? _seenAt;
  Timer? _pulse, _turn;
  Future<void>? _sending;
  int _request = 0, _loop = 0, _misses = 0;
  bool _isForeground = true, _isOnTop = true;

  bool get _isHost => state.room?.isHost ?? false;

  // 방장은 위에 다른 화면을 열어도 끊긴 것으로 보이지 않게 계속 알린다. 앱이 뒤로 가면 멈춘다
  bool get _isLooking => _isForeground && (_isOnTop || _isHost);

  /// 서버의 지금 시각.
  DateTime now() => _clock?.now ?? DateTime.now();

  @override
  QuizRoomView build() {
    // 로그인하거나 풀리면 받을 것이 달라져 처음부터 다시 받는다
    ref.watch(sessionTokenProvider);
    final lifecycle = AppLifecycleListener(
      onHide: () => _look(foreground: false),
      onShow: () => _look(foreground: true),
    );
    ref.onDispose(() {
      lifecycle.dispose();
      _stop();
    });
    _clock = null;
    _misses = 0;
    unawaited(Future.microtask(_start));
    return const QuizRoomView();
  }

  void setOnTop(bool isOnTop) => _look(onTop: isOnTop);

  void _look({bool? foreground, bool? onTop}) {
    final before = _isLooking;
    _isForeground = foreground ?? _isForeground;
    _isOnTop = onTop ?? _isOnTop;
    if (_isLooking != before) _isLooking ? _start() : _stop();
  }

  void _stop() {
    _loop++;
    _pulse?.cancel();
    _turn?.cancel();
  }

  /// 방을 받고 바로 한 번 묻는다. 돌아온 방장이 이어졌다고 알리는 때를 1초 미루지 않는다.
  Future<void> _start() async {
    if (!ref.mounted || !_isLooking) return;
    _stop();
    final loop = _loop;
    await refresh();
    if (ref.mounted && loop == _loop) await _beat(loop);
  }

  Future<void> _beat(int loop) async {
    final room = state.room;
    if (room != null && !state.isGone) {
      final asked = _ask(room, loop);
      _sending = asked;
      await asked;
    } else if (room == null && !state.isGone) {
      await refresh();
    }
    if (ref.mounted && loop == _loop && !state.isGone) _pulse = Timer(_pulseGap, () => _beat(loop));
  }

  Future<void> _ask(QuizRoom room, int loop) async {
    try {
      final pulse =
          await (room.isHost
                  ? _repository.sendHostPulse(_id)
                  : _repository.getPulse(_id, watcherId: room.isJoined ? null : _watcherId))
              .timeout(_pulseLimit);
      if (!ref.mounted || loop != _loop) return;
      _misses = 0;
      _sync(pulse.now);
      state = QuizRoomView(
        room: state.room,
        playerCount: pulse.playerCount,
        answeredCount: pulse.answeredCount,
        hostDeadline: pulse.hostDeadline,
      );
      if (pulse.version != state.room?.version) await refresh();
    } catch (error) {
      if (!ref.mounted || loop != _loop) return;
      if (error is AppException && error.statusCode == 404) {
        state = state._with(failure: error);
      } else if (++_misses >= _lostAfter) {
        state = state._with(lostUntil: (_seenAt ?? now()).add(_hostWait));
      }
    }
  }

  // 응답이 늦게 올수록 서버 시각이 뒤처져 보인다. 가장 빨리 온 것이 가장 맞다
  void _sync(DateTime serverTime) {
    final next = ServerClock(serverTime), clock = _clock;
    if (clock == null || clock.hasDrifted || next.now.isAfter(clock.now)) _clock = next;
    _seenAt = now();
  }

  /// 방을 다시 받는다. 보던 것이 있으면 실패해도 그대로 둔다.
  Future<void> refresh() async {
    final mine = ++_request;
    try {
      final room = await _repository.getRoom(_id, isMember: ref.read(sessionStoreProvider).isLoggedIn);
      if (ref.mounted && mine == _request) _show(room);
    } catch (error) {
      if (!ref.mounted || mine != _request) return;
      state = state._with(failure: error);
      if (!state.isGone) _waitForTurn();
    }
  }

  /// 받지 못한 화면에서 다시 받는다.
  void retry() {
    state = const QuizRoomView();
    _start();
  }

  void _show(QuizRoom room) {
    _sync(room.now);
    state = QuizRoomView(
      room: room,
      playerCount: room.playerCount,
      answeredCount: room.answeredCount,
      hostDeadline: room.hostDeadline,
    );
    _waitForTurn();
  }

  /// 모두의 화면이 같은 때에 넘어가게 문제가 시작하고 끝나는 시각에 바로 받는다. 서버가 아직 넘어가지 않았으면 곧 다시 받는다.
  void _waitForTurn() {
    _turn?.cancel();
    final room = state.room, question = room?.question;
    final at = switch (room?.phase) {
      QuizPhase.ready => question!.startsAt,
      QuizPhase.question => question!.endsAt,
      _ => null,
    };
    if (at == null || !_isLooking) return;
    final left = at.difference(now());
    _turn = Timer(left > Duration.zero ? left : _againGap, refresh);
  }

  /// 방장이 누른 일의 답으로 온 방을 바로 보인다. 먼저 보낸 물음의 답은 버린다.
  Future<void> act(Future<QuizRoom> Function(QuizRepository repository) action) async {
    final room = await action(_repository);
    if (!ref.mounted) return;
    _request++;
    _show(room);
  }

  Future<void> answer(int number, String answer) => _repository.answer(_id, number, answer);

  /// 방에서 나간다. 방장이면 잠깐 나가기라, 늦게 닿은 신호가 돌아온 것으로 읽히지 않게 먼저 멈춘다.
  Future<void> leave() async {
    _stop();
    await _sending;
    try {
      await _repository.leave(_id);
    } catch (_) {
      unawaited(_start());
      rethrow;
    }
  }
}
