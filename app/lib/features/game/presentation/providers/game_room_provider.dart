import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/new_id.dart';
import '../../../event/presentation/providers/server_clock.dart';
import '../../domain/entities/game.dart';
import '../../domain/repositories/game_repository.dart';
import '../../game_providers.dart';

const _pulseGap = Duration(seconds: 1);
const _pulseLimit = Duration(seconds: 3);
const _againGap = Duration(milliseconds: 250);

/// 이만큼 이어서 답을 받지 못하면 끊겼다고 알린다.
const _lostAfter = 3;

/// 정해진 결과까지의 움직임. [elapsed]는 이미 지난 시간이라, 늦게 들어온 화면도 모두와 같은 자리에서 움직인다.
class GameMotion {
  const GameMotion(this.elapsed);

  final Duration Function() elapsed;
}

/// 방 화면이 보는 것. [room]이 없으면 받는 중이거나([failure]가 null) 받지 못했다.
class GameRoomView {
  const GameRoomView({
    this.room,
    this.failure,
    this.isLost = false,
    this.watcherCount = 0,
    this.motion,
    this.shownNumber = 0,
  });

  final GameRoom? room;
  final Object? failure;
  final bool isLost;
  final int watcherCount;

  /// 지금 움직이고 있으면 있다.
  final GameMotion? motion;

  /// 다 움직여서 결과를 보인 번호.
  final int shownNumber;

  /// 닫혔거나 사라진 방.
  bool get isGone => (room?.isClosed ?? false) || _isMissing(failure) || room == null && _isBadId(failure);

  /// 돌렸고 아직 시작하기 전이다.
  bool get isWaiting => room?.spin != null && room!.spin!.result == null;

  /// 결과가 나오기 전이라 아무것도 바꿀 수 없다.
  bool get isTurning => isWaiting || motion != null;

  static bool _isMissing(Object? error) => error is AppException && error.statusCode == 404;

  static bool _isBadId(Object? error) => error is AppException && error.statusCode == 400;

  GameRoomView _with({GameRoom? room, Object? failure, bool? isLost, int? watcherCount}) => GameRoomView(
    room: room ?? this.room,
    failure: failure ?? this.failure,
    isLost: isLost ?? this.isLost,
    watcherCount: watcherCount ?? this.watcherCount,
    motion: motion,
    shownNumber: shownNumber,
  );
}

final gameRoomProvider = NotifierProvider.autoDispose.family<GameRoomNotifier, GameRoomView, String>(
  GameRoomNotifier.new,
);

/// 같이 하는 방 하나. 1초마다 방이 바뀌었는지만 묻고 바뀌었을 때만 새로 받는다. 돌리면 서버가 정한 때에 모두가 함께 결과를 받아,
/// 서버 시각에 맞춰 같은 자리에서 움직인다. 채팅의 실시간 연결은 로그인한 회원만 쓸 수 있어 구경하는 사람에게는 쓸 수 없다.
class GameRoomNotifier extends Notifier<GameRoomView> {
  GameRoomNotifier(this._id);

  final String _id;
  final _watcherId = newId();

  GameRepository get _repository => ref.read(gameRepositoryProvider);

  ServerClock? _clock;

  /// 움직이고 있거나 움직이기를 마친 번호. 다시 받아도 한 번만 움직인다.
  int? _movingNumber;
  Timer? _pulse, _result;
  int _request = 0, _loop = 0, _misses = 0;
  bool _isForeground = true, _isOnTop = true;

  bool get _isLooking => _isForeground && _isOnTop;

  @override
  GameRoomView build() {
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
    _movingNumber = null;
    _misses = 0;
    unawaited(Future.microtask(_start));
    return const GameRoomView();
  }

  /// 위에 다른 화면이 열리면 묻기를 멈추고, 돌아오면 지금의 방을 다시 받는다.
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
    _result?.cancel();
  }

  Future<void> _start() async {
    if (!ref.mounted || !_isLooking) return;
    _stop();
    final loop = _loop;
    await refresh();
    _next(loop);
  }

  void _next(int loop) {
    if (ref.mounted && loop == _loop && !state.isGone) _pulse = Timer(_pulseGap, () => _beat(loop));
  }

  Future<void> _beat(int loop) async {
    try {
      final beat = await _repository
          .getPulse(_id, watcherId: state.room?.isJoined ?? false ? null : _watcherId)
          .timeout(_pulseLimit);
      if (!ref.mounted || loop != _loop) return;
      _misses = 0;
      if (state.isLost || state.watcherCount != beat.watcherCount) {
        state = state._with(isLost: false, watcherCount: beat.watcherCount);
      }
      if (beat.version != state.room?.version || beat.isClosed != state.room?.isClosed) await refresh();
    } catch (error) {
      if (!ref.mounted || loop != _loop) return;
      if (GameRoomView._isMissing(error)) {
        state = state._with(failure: error);
      } else if (++_misses >= _lostAfter && !state.isLost) {
        state = state._with(isLost: true);
      }
    }
    _next(loop);
  }

  /// 방을 다시 받는다. 보던 것이 있으면 실패해도 그대로 둔다.
  Future<void> refresh() async {
    final mine = ++_request;
    try {
      final room = await _repository.getRoom(_id, isMember: ref.read(sessionStoreProvider).isLoggedIn);
      if (ref.mounted && mine == _request) _put(room);
    } catch (error) {
      if (!ref.mounted || mine != _request) return;
      state = state._with(failure: error);
      if (state.isWaiting) _waitForResult(_pulseGap);
    }
  }

  /// 받지 못한 화면에서 다시 받는다.
  void retry() {
    state = const GameRoomView();
    _start();
  }

  void _put(GameRoom room) {
    // 늦게 온 이전 응답은 버린다
    final old = state.room;
    if (old != null &&
        (room.version < old.version ||
            room.version == old.version && old.spin?.result != null && room.spin?.result == null)) {
      return;
    }
    final spin = room.spin;
    final hasEnded = spin == null || !spin.endsAt.isAfter(room.now);
    var motion = state.motion;
    if (hasEnded || spin.result == null) {
      motion = null;
      _movingNumber = null;
    }
    // 움직이는 중에 다시 받아도 보던 시계를 쓴다. 시계를 바꾸면 움직임이 튄다. 기기가 잠들었다 깼으면 다시 맞춘다
    if (motion == null || (_clock?.hasDrifted ?? true)) _clock = ServerClock(room.now);
    if (!hasEnded && spin.result != null && _movingNumber != spin.number) {
      _movingNumber = spin.number;
      motion = GameMotion(() => _clock!.now.difference(spin.startsAt));
    }
    // 다 돌고 난 뒤에 들어왔으면 움직이지 않고 바로 보인다
    final shown = hasEnded ? room.spinCount : spin.number - 1;
    state = GameRoomView(
      room: room,
      watcherCount: room.watcherCount,
      motion: motion,
      shownNumber: shown > state.shownNumber ? shown : state.shownNumber,
    );
    _result?.cancel();
    if (state.isWaiting) {
      final left = spin!.startsAt.difference(_clock!.now);
      _waitForResult(left > Duration.zero ? left : _againGap);
    }
  }

  // 결과는 돌기 시작한 뒤에야 받을 수 있다
  void _waitForResult(Duration left) {
    _result?.cancel();
    if (_isLooking) _result = Timer(left, refresh);
  }

  /// 결과까지 다 움직였다.
  void finish() {
    state = GameRoomView(
      room: state.room,
      isLost: state.isLost,
      watcherCount: state.watcherCount,
      shownNumber: state.room?.spinCount ?? 0,
    );
  }

  /// 돌린다. 여러 번 눌려도 화면에 보이던 횟수를 함께 보내 한 번만 돌아간다.
  Future<void> spin() async {
    final room = await _repository.spin(_id, state.room!.spinCount);
    if (ref.mounted) _put(room);
  }

  Future<void> leave() => _repository.leave(_id);

  Future<void> join(String nickname) async {
    await _repository.join(_id, nickname);
    if (ref.mounted) await refresh();
  }

  Future<void> changeSetup(GameType game, GameSetup setup) async {
    await _repository.changeSetup(_id, game, setup);
    if (ref.mounted) await refresh();
  }
}
