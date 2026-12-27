import 'dart:async';

/// 서버 시각에 맞춘 시계. 기기 시각은 틀릴 수 있어 앞으로 흐른 시간만 기기에서 잰다.
/// 응답이 오는 데 걸린 시간은 더하지 않는다. 더하면 여는 시각보다 일찍 열려 거절될 수 있고, 더하지 않으면 그만큼만 늦다.
class ServerClock {
  ServerClock(this._server) : _device = DateTime.now();

  static const _maxDrift = Duration(seconds: 2);

  final DateTime _server;
  final DateTime _device;
  final _elapsed = Stopwatch()..start();

  DateTime get now => _server.add(_elapsed.elapsed);

  /// 휴대폰이 잠들면 스톱워치가 멈추고, 설정에서 시각을 바꾸면 기기 시계가 튄다. 둘의 흐름이 벌어졌으면 서버에 다시 맞춰야 한다.
  bool get hasDrifted => (DateTime.now().difference(_device) - _elapsed.elapsed).abs() > _maxDrift;

  /// 맞춘 뒤로 흐른 시간. 잠들었던 시간도 센다.
  Duration get age {
    final device = DateTime.now().difference(_device);
    return device > _elapsed.elapsed ? device : _elapsed.elapsed;
  }
}

/// 서버에 맞춘 지금을 초가 바뀔 때와 여는 때에 알려 준다. 시계가 벌어지면 [onDrift]로 다시 맞추게 한다.
class ServerTicker {
  ServerTicker({required this.onTick, required this.onDrift});

  static const _resyncGap = Duration(seconds: 5);

  final void Function(DateTime now) onTick;
  final void Function() onDrift;

  Timer? _timer;
  Stopwatch? _sinceResync;

  void start(ServerClock clock, {DateTime? opensAt}) {
    stop();
    if (clock.hasDrifted && (_sinceResync == null || _sinceResync!.elapsed > _resyncGap)) {
      _sinceResync = Stopwatch()..start();
      onDrift();
    }
    final now = clock.now;
    const second = Duration.microsecondsPerSecond;
    final toSecond = Duration(microseconds: second - now.microsecondsSinceEpoch % second);
    final toOpen = opensAt?.difference(now) ?? Duration.zero;
    // 타이머는 1밀리초보다 작은 값을 버려, 조금 일찍 울리지 않게 하나를 더한다
    _timer = Timer(
      (toOpen > Duration.zero && toOpen < toSecond ? toOpen : toSecond) + const Duration(milliseconds: 1),
      () => start(clock, opensAt: opensAt),
    );
    onTick(now);
  }

  void stop() => _timer?.cancel();
}
