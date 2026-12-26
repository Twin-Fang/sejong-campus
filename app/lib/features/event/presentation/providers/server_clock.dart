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
