import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/push/push_system.dart';
import '../../data/repositories/study_timer_repository.dart';
import '../../domain/entities/study_timer.dart';
import '../../study_timer_providers.dart';

const _channel = MethodChannel('sejongcampus/device');
const _key = 'study_run';
final _isIos = defaultTargetPlatform == TargetPlatform.iOS;
const _allowed = Duration(seconds: 10);
const _retryGap = Duration(seconds: 10);

/// 앱을 나간 일 하나. [leftAt]은 나간 때의 기기 시각(밀리초)이고, 서버가 차례와 되풀이를 가리는 번호로도 쓴다.
/// [isJudged]가 false면 화면을 끈 것인지 아직 모른다.
class _Leaving {
  _Leaving(this.leftAt, {this.returnedAt, this.isJudged = false});

  final int leftAt;
  int? returnedAt;
  bool isJudged;
}

/// 앱을 켜 둔 동안 늘 살아 있으면서, 이 기기에서 시작한 타이머가 도는 동안 다른 앱으로 나갔는지 보고 서버에 알린다.
/// 값은 알린 뒤에 서버가 준 상태다. 앱이 꺼지거나 네트워크가 끊겨도 이어서 알리게 기기에 적어 둔다.
final studyGuardProvider = NotifierProvider<StudyGuard, StudyStatus?>(StudyGuard.new);

class StudyGuard extends Notifier<StudyStatus?> {
  // 잠긴 동안에도 지울 수 있어야 한다
  static const _storage = FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
  );

  StudyTimerRepository get _repository => ref.read(studyTimerRepositoryProvider);

  String? _id;
  final _leavings = <_Leaving>[];
  Timer? _retry;

  // 최근 앱 화면처럼 앱이 아직 보이는 채로 덮인 것. 거기서 앱을 끄면 가려졌다는 신호가 없을 수 있어, 다시 켰을 때 알게 적어만 둔다
  _Leaving? _covered;

  // 마지막으로 받은 상태와 받은 때의 기기 시각. 잠금화면의 시간을 기기 시각으로 바꾸는 데 쓴다
  ({StudyStatus status, DateTime at})? _last;

  // iPhone에서 나간 것으로 알렸지만 늦은 잠금 신호로 되돌릴 수 있는 동안. 지우면 뒤에서 다시 만들 수 없어 그대로 둔다
  bool _isUndoable = false;

  // 적어 둔 것을 다 읽었을 때. 그 전에는 이 기기의 기록인지 모른다
  late final Future<void> _loaded;

  // 나갔다와 돌아왔다가 섞이지 않게 하나씩 한다
  late Future<void> _work;

  @override
  StudyStatus? build() {
    final lifecycle = AppLifecycleListener(
      onInactive: _onInactive,
      onResume: _onResume,
      onHide: _onHide,
      onShow: _onShow,
    );
    ref.onDispose(() {
      lifecycle.dispose();
      _retry?.cancel();
    });
    _work = _loaded = _load();
    ref.listen(sessionTokenProvider, (_, token) {
      if (token == null) watch(null);
    });
    return null;
  }

  /// 이 기기에서 시작한 기록을 본다. null이면 그만 본다.
  void watch(String? id) {
    if (id == _id) return;
    _id = id;
    _leavings.clear();
    _covered = null;
    _last = null;
    _retry?.cancel();
    unawaited(_save());
    if (id == null) unawaited(hideStudyTime());
  }

  /// 서버에서 받은 상태에 잠금화면의 시간을 맞춘다.
  void follow(StudyStatus status) {
    if (status.running == null) settle();
    _last = (status: status, at: DateTime.now());
    unawaited(_loaded.then((_) => _showTime()));
  }

  /// 이 기기에서 시작한 기록이 도는 동안만 보인다. 앱을 나가 있으면 돌아올 수 있는 때까지만 보여, 그사이 앱이 꺼져도 사라진다.
  Future<void> _showTime() async {
    final last = _last, running = last?.status.running;
    if (last == null || _isUndoable) return;
    if (running == null || running.id != _id) return hideStudyTime();
    // 휴대폰 시계가 틀려도 흐른 시간이 맞게 서버의 지금과 견준다
    DateTime onDevice(DateTime time) => last.at.add(time.difference(last.status.now));
    var endsAt = onDevice(running.limitAt);
    final leaving = _leavings.lastOrNull;
    if (leaving != null && leaving.isJudged && leaving.returnedAt == null) {
      // iPhone은 정한 때에 지워 주지 않아 바로 지운다. 돌아오면 앱이 앞에 있어 다시 만들 수 있다
      if (_isIos) return hideStudyTime();
      final goneAt = DateTime.fromMillisecondsSinceEpoch(leaving.leftAt).add(_allowed);
      if (goneAt.isBefore(endsAt)) endsAt = goneAt;
    }
    final timeout = endsAt.difference(DateTime.now());
    if (timeout <= Duration.zero) return hideStudyTime();
    await showStudyTime(startedAt: onDevice(running.startedAt), timeout: timeout);
  }

  /// 기록이 끝났다. 아직 알리지 못한 나감이 있으면 알린 뒤에 그만 본다.
  void settle() {
    if (_leavings.isEmpty) watch(null);
  }

  /// 밀린 것을 모두 알릴 때까지 기다린다.
  Future<void> flush() => _enqueue(_flush);

  Future<void> _enqueue(Future<void> Function() job) => _work = _work.then((_) => job(), onError: (_) => job());

  void _onInactive() {
    if (_id == null) return;
    _covered = _Leaving(DateTime.now().millisecondsSinceEpoch);
    unawaited(_save());
  }

  void _onResume() {
    if (_covered == null) return;
    _covered = null;
    unawaited(_save());
  }

  void _onHide() {
    if (_id == null) return;
    _covered = null;
    final leaving = _Leaving(DateTime.now().millisecondsSinceEpoch);
    _leavings.add(leaving);
    unawaited(_save());
    // 화면이 꺼졌는지는 지금 봐야 해서 앞의 일을 기다리지 않는다
    final answer = _hasLeft();
    unawaited(
      _enqueue(() async {
        if (await answer) {
          leaving.isJudged = true;
          _isUndoable = _isIos;
          unawaited(_showTime());
          await _flush();
          if (_isIos && (await _channel.invokeMethod<bool>('wasLocked') ?? false)) {
            // 화면만 껐다. 나가지 않은 것으로 되돌린다
            leaving.returnedAt = leaving.leftAt;
            await _save();
            await _flush();
          }
          _isUndoable = false;
          // 뒤에서 도는 시간이 끝나기 전에 마친다
          if (_isIos) await _showTime();
        } else {
          _leavings.remove(leaving);
          await _save();
        }
        if (_isIos) await _channel.invokeMethod<void>('endLeave');
      }),
    );
  }

  void _onShow() {
    if (_leavings.isEmpty) return;
    _leavings.last.returnedAt ??= DateTime.now().millisecondsSinceEpoch;
    unawaited(_save());
    unawaited(flush());
  }

  /// 화면을 끄거나 잠근 것, 전화, 앱이 연 시스템 화면이면 false다. 알 수 없어도 false다.
  Future<bool> _hasLeft() async {
    try {
      return await _channel.invokeMethod<bool>('hasLeft') ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// 앞에서부터 알린다. 서버에 닿지 못하면 남겨 두고 잠시 뒤에 다시 한다.
  Future<void> _flush() async {
    _retry?.cancel();
    final id = _id;
    for (final leaving in _leavings.where((it) => it.isJudged).toList()) {
      final now = DateTime.now().millisecondsSinceEpoch, returnedAt = leaving.returnedAt;
      final isBack = returnedAt != null && returnedAt - leaving.leftAt <= _allowed.inMilliseconds;
      final StudyStatus status;
      try {
        status = isBack
            ? await _repository.comeBack(id!, leaving.leftAt)
            : await _repository.leaveApp(id!, leaving.leftAt, secondsAgo: (now - leaving.leftAt).clamp(0, now) ~/ 1000);
      } on AppException catch (error) {
        if (id != _id) return;
        final code = error.statusCode ?? 500;
        // 없어진 기록이거나 받지 않는 요청이면 다시 보내도 같다
        if (code >= 400 && code < 500 && code != 429) return watch(null);
        _retry = Timer(_retryGap, () => unawaited(flush()));
        return;
      }
      if (id != _id) return;
      // 보내는 사이에 돌아왔으면 돌아온 것도 알려야 한다
      if (returnedAt != null) _leavings.remove(leaving);
      await _save();
      state = status;
      follow(status);
      if (status.running?.id != id && leaving.returnedAt != null) settle();
    }
  }

  // {"id": 기록, "leavings": [[나간 때, 돌아온 때]]}
  Future<void> _load() async {
    try {
      final text = await _storage.read(key: _key);
      if (_id != null) return;
      if (text == null) return await hideStudyTime();
      final json = jsonDecode(text) as Map<String, dynamic>;
      _id = json['id'] as String;
      for (final row in json['leavings'] as List) {
        // 판단하기 전에 앱이 꺼졌으면 잠그지 않고 앱을 끈 것이다
        _leavings.add(_Leaving((row as List)[0] as int, returnedAt: row[1] as int?, isJudged: true));
      }
    } catch (error) {
      debugPrint('보던 타이머를 읽지 못함: ${error.runtimeType}');
      return;
    }
    final shown = WidgetsBinding.instance.lifecycleState;
    if (shown == null || shown == AppLifecycleState.resumed || shown == AppLifecycleState.inactive) _onShow();
    if (_leavings.isEmpty) unawaited(_enqueue(_check));
  }

  /// 앱이 꺼진 동안 끝났거나 잠금화면의 시간이 사라졌을 수 있어, 켤 때 한 번 맞춘다.
  Future<void> _check() async {
    if (_id == null) return;
    try {
      follow(await _repository.getStatus());
    } on AppException catch (error) {
      debugPrint('보던 타이머를 확인하지 못함: ${error.statusCode}');
    }
  }

  Future<void> _save() async {
    final id = _id;
    try {
      await (id == null
          ? _storage.delete(key: _key)
          : _storage.write(
              key: _key,
              value: jsonEncode({
                'id': id,
                'leavings': [
                  for (final it in [..._leavings, ?_covered]) [it.leftAt, it.returnedAt],
                ],
              }),
            ));
    } catch (error) {
      debugPrint('보던 타이머를 적지 못함: ${error.runtimeType}');
    }
  }
}
