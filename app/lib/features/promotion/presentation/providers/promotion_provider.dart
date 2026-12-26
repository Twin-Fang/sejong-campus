import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../event/presentation/providers/send_with_retry.dart';
import '../../../event/presentation/providers/server_clock.dart';
import '../../domain/entities/promotion.dart';
import '../../domain/repositories/promotion_repository.dart';
import '../../promotion_providers.dart';

const _revisitGap = Duration(seconds: 10);
const _resultSpread = Duration(seconds: 10);
const _resultAfter = Duration(seconds: 1);
const _resultAgain = Duration(seconds: 30);
const _soldOutAfter = Duration(seconds: 2);
const _soldOutSpread = Duration(seconds: 8);

/// 이벤트 화면이 보는 것. [promotion]이 없으면 받는 중이거나([failure]가 null) 받지 못했다.
/// [now]는 서버에 맞춘 지금이고, [problem]은 선착순으로 받지 못한 까닭이다.
typedef PromotionView = ({Promotion? promotion, DateTime now, Object? failure, bool isPressing, String? problem});

final promotionProvider = NotifierProvider.autoDispose.family<PromotionNotifier, PromotionView, String>(
  PromotionNotifier.new,
);

/// 이벤트 하나와 나의 참여. 서버에는 화면을 열 때와 누를 때, 결과가 나오는 때에만 묻는다. 여는 순간에는 묻지 않고 스스로 열린다.
class PromotionNotifier extends Notifier<PromotionView> {
  PromotionNotifier(this._id);

  final String _id;

  PromotionRepository get _repository => ref.read(promotionRepositoryProvider);

  ServerClock? _clock;
  int _turn = 0;
  bool _isShown = true;
  Timer? _result, _recheck, _soldOut;
  late final _ticker = ServerTicker(onTick: _onTick, onDrift: refresh);

  @override
  PromotionView build() {
    ref.watch(sessionTokenProvider);
    final lifecycle = AppLifecycleListener(onHide: _onHide, onShow: _onShow);
    ref.onDispose(() {
      lifecycle.dispose();
      _stopTimers();
      _soldOut?.cancel();
    });
    _clock = null;
    _turn++;
    unawaited(Future.microtask(refresh));
    return (promotion: null, now: DateTime.now(), failure: null, isPressing: false, problem: null);
  }

  /// 이벤트를 다시 읽는다. 보던 것이 있으면 실패해도 그대로 둔다.
  Future<void> refresh() async {
    final mine = ++_turn;
    try {
      final promotion = await _repository.getPromotion(_id);
      if (!ref.mounted || mine != _turn) return;
      _clock = ServerClock(promotion.serverTime);
      _show(promotion);
    } catch (error) {
      if (ref.mounted && mine == _turn && state.promotion == null) _set(failure: error);
    }
  }

  /// 받지 못한 화면에서 다시 받는다.
  void retry() {
    _set();
    refresh();
  }

  /// 화면을 다시 볼 때 부른다. 조건을 채우러 다녀왔거나 발표할 때가 지났으면 새로 받는다.
  void revisit() {
    final promotion = state.promotion, clock = _clock;
    if (promotion == null || clock == null) return;
    final summary = promotion.summary, now = clock.now;
    final isWaiting = summary.stageAt(now) != PromotionStage.ended && !promotion.isConditionMet;
    final isLate = promotion.isAwaiting && !summary.announceAt!.isAfter(now) && clock.age > _revisitGap;
    if (isWaiting || isLate) refresh();
  }

  void _show(Promotion promotion) {
    state = (
      promotion: promotion,
      now: _clock!.now,
      failure: null,
      isPressing: state.isPressing,
      problem: state.problem,
    );
    if (_isShown) _startTimers();
  }

  void _set({Object? failure, bool? isPressing, String? problem}) => state = (
    promotion: state.promotion,
    now: state.now,
    failure: failure,
    isPressing: isPressing ?? state.isPressing,
    problem: problem,
  );

  void _stopTimers() {
    _ticker.stop();
    _result?.cancel();
    _recheck?.cancel();
  }

  void _startTimers() {
    _stopTimers();
    final promotion = state.promotion!, summary = promotion.summary;
    _ticker.start(_clock!, opensAt: summary.startsAt);
    final now = _clock!.now;
    if (promotion.isAwaiting) {
      final left = summary.announceAt!.difference(now);
      // 모두 같은 순간에 묻지 않게 흩는다
      _result = Timer((left > Duration.zero ? left + _resultAfter : _resultAgain) + randomPart(_resultSpread), refresh);
    }
    if (summary.kind == PromotionKind.firstCome && summary.mine == null) {
      final delay = recheckDelay(summary.startsAt, now);
      if (delay != null) _recheck = Timer(delay, refresh);
    }
  }

  void _onTick(DateTime now) => state = (
    promotion: state.promotion,
    now: now,
    failure: state.failure,
    isPressing: state.isPressing,
    problem: state.problem,
  );

  void _onHide() {
    _isShown = false;
    _stopTimers();
  }

  void _onShow() {
    _isShown = true;
    if (_clock != null && state.promotion != null) _startTimers();
  }

  /// 선착순으로 받는다. 여러 번 눌러도 답이 올 때까지 한 번만 보낸다. 받았으면 true다.
  Future<bool> press() async {
    if (state.isPressing || state.promotion == null) return false;
    _set(isPressing: true);
    try {
      final isWon = await sendWithRetry(
        () => _repository.press(_id),
        recheck: () => _repository.getPromotion(_id),
        isAlive: () => ref.mounted,
      );
      if (!ref.mounted) return false;
      if (isWon) {
        await refresh();
        if (!ref.mounted) return false;
      } else {
        // 몰리는 때라 먼저 알리고, 누가 받았는지는 흩어져서 다시 받는다
        _turn++;
        _show(state.promotion!.soldOut());
        _soldOut = Timer(_soldOutAfter + randomPart(_soldOutSpread), refresh);
      }
      _set(isPressing: false);
      return isWon;
    } catch (error) {
      if (!ref.mounted) return false;
      _set(isPressing: false, problem: errorMessageOf(error));
      // 그사이 끝나거나 멈춘 이벤트면 화면도 그 상태로 바꾼다
      if (error is AppException && (error.statusCode ?? 500) < 429) await refresh();
      return false;
    }
  }
}

final _promotionPath = RegExp(r'^/promotions/([^/?]+)$');

/// 보고 있는 이벤트의 알림이 앱을 켠 채로 왔으면 그 화면을 다시 읽는다. 여는 알림은 참여하기 전이라 다시 읽지 않는다.
void refreshOpenPromotion(ProviderContainer container, Object? path) {
  final id = _promotionPath.firstMatch('$path')?.group(1);
  if (id == null || !container.exists(promotionProvider(id))) return;
  if (container.read(promotionProvider(id)).promotion?.summary.mine != null) {
    container.read(promotionProvider(id).notifier).refresh();
  }
}
