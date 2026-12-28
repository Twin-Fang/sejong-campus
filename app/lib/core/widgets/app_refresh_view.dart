import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart' show CupertinoSliverRefreshControl, RefreshIndicatorMode;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_haptics.dart';
import '../theme/app_motion.dart';
import '../theme/app_space.dart';

/// 당겨서 새로 고치는 스크롤 화면.
/// 당긴 만큼 점 다섯 개가 왼쪽부터 켜지고, 다 켜지면 진동과 함께 물결친다.
/// 손을 떼면 점 자리에서 빛이 화면 끝까지 번지고, 불러오는 동안 되풀이한다.
/// "동작 줄이기"를 켰으면 켜진 점만 보인다.
class AppRefreshView extends StatelessWidget {
  const AppRefreshView({
    super.key,
    required this.onRefresh,
    required this.slivers,
    this.header,
    this.keyboardDismissBehavior = ScrollViewKeyboardDismissBehavior.manual,
  });

  /// `ListView` 자리에 쓴다.
  AppRefreshView.list({
    super.key,
    required this.onRefresh,
    required List<Widget> children,
    EdgeInsetsGeometry padding = EdgeInsets.zero,
    this.keyboardDismissBehavior = ScrollViewKeyboardDismissBehavior.manual,
  }) : header = null,
       slivers = [
         SliverPadding(
           padding: padding,
           sliver: SliverList.list(children: children),
         ),
       ];

  /// `SingleChildScrollView` 자리에 쓴다.
  AppRefreshView.box({
    super.key,
    required this.onRefresh,
    required Widget child,
    EdgeInsetsGeometry padding = EdgeInsets.zero,
  }) : header = null,
       keyboardDismissBehavior = ScrollViewKeyboardDismissBehavior.manual,
       slivers = [
         SliverPadding(
           padding: padding,
           sliver: SliverToBoxAdapter(child: child),
         ),
       ];

  final Future<void> Function() onRefresh;
  final List<Widget> slivers;

  /// 당겨도 제자리에 있는 머리줄. 당김 표시는 그 아래에 나온다.
  final Widget? header;
  final ScrollViewKeyboardDismissBehavior keyboardDismissBehavior;

  @override
  Widget build(BuildContext context) => CustomScrollView(
    keyboardDismissBehavior: keyboardDismissBehavior,
    // Android에서도 끝에서 당겨져야 표시가 나온다. 내용이 짧아도 당길 수 있다
    physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
    slivers: [
      ?header,
      CupertinoSliverRefreshControl(
        onRefresh: onRefresh,
        builder: (_, mode, pulled, trigger, extent) =>
            _Indicator(mode: mode, pulled: pulled, trigger: trigger, extent: extent),
      ),
      ...slivers,
    ],
  );
}

// 점 수, 지름, 간격, 물결 높이
const _count = 5;
const _size = 8.0;
const _gap = 6.0;
const _lift = 10.0;
const _width = _count * _size + (_count - 1) * _gap;

class _Indicator extends StatefulWidget {
  const _Indicator({required this.mode, required this.pulled, required this.trigger, required this.extent});

  final RefreshIndicatorMode mode;
  final double pulled;
  final double trigger;
  final double extent;

  @override
  State<_Indicator> createState() => _IndicatorState();
}

class _IndicatorState extends State<_Indicator> with SingleTickerProviderStateMixin {
  late final _wave = AnimationController(vsync: this, duration: AppMotion.loop);
  final _dots = GlobalKey();
  Timer? _glowAgain;
  // 이번 당김에서 빛을 냈는지, 손을 뗐는지
  bool _glowed = false;
  bool _released = false;

  /// 다 당긴 때부터 새로 고침이 끝날 때까지. 먼저 끝나도 잡고 있는 동안은 물결친다.
  bool get _waving => switch (widget.mode) {
    RefreshIndicatorMode.armed || RefreshIndicatorMode.refresh => true,
    RefreshIndicatorMode.done => !_released,
    _ => false,
  };

  @override
  void initState() {
    super.initState();
    // 컨트롤의 상태는 손을 뗀 순간을 알려 주지 않아 직접 듣는다
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(_Indicator old) {
    super.didUpdateWidget(old);
    if (widget.mode == RefreshIndicatorMode.armed && old.mode != RefreshIndicatorMode.armed) AppHaptics.select();
    _sync();
  }

  @override
  void dispose() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    // 이미 번지는 빛은 끝까지 간 뒤 스스로 걷힌다
    _glowAgain?.cancel();
    _wave.dispose();
    super.dispose();
  }

  void _sync() {
    if (widget.mode == RefreshIndicatorMode.refresh) _released = true;
    if (MediaQuery.disableAnimationsOf(context)) return;
    if (_waving) {
      if (!_wave.isAnimating) _wave.repeat();
    } else {
      _wave
        ..stop()
        ..value = 0;
    }
    switch (widget.mode) {
      case RefreshIndicatorMode.armed:
        break;
      case RefreshIndicatorMode.refresh:
        _startGlow();
      case RefreshIndicatorMode.done:
        _glowAgain?.cancel();
      case RefreshIndicatorMode.inactive || RefreshIndicatorMode.drag:
        _glowAgain?.cancel();
        _glowed = false;
        _released = false;
    }
  }

  void _onPointer(PointerEvent event) {
    if (event is! PointerUpEvent && event is! PointerCancelEvent) return;
    if (widget.mode == RefreshIndicatorMode.inactive || widget.mode == RefreshIndicatorMode.drag) return;
    setState(() => _released = true);
    _startGlow();
    _sync();
  }

  void _startGlow() {
    if (_glowed || MediaQuery.disableAnimationsOf(context)) return;
    _glowed = true;
    _spawnGlow();
    if (widget.mode != RefreshIndicatorMode.done) {
      _glowAgain = Timer.periodic(AppMotion.glow, (_) => _spawnGlow());
    }
  }

  /// 빛은 표시 칸을 넘어 화면 전체로 번져야 해서 앱 맨 위 층에 띄운다.
  void _spawnGlow() {
    // 배치 중에 불릴 수 있어 다음 장면에 점 자리를 잰다
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final overlay = Overlay.of(context, rootOverlay: true);
      final layer = overlay.context.findRenderObject() as RenderBox?;
      final dots = _dots.currentContext?.findRenderObject() as RenderBox?;
      if (layer == null || dots == null || !dots.attached || !dots.hasSize) return;
      final center = dots.localToGlobal(dots.size.center(Offset.zero), ancestor: layer);
      late final OverlayEntry entry;
      entry = OverlayEntry(
        builder: (_) => _Glow(
          center: center,
          onDone: () {
            entry.remove();
            entry.dispose();
          },
        ),
      );
      overlay.insert(entry);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final waving = _waving;
    // 조금 당겼을 때부터 서서히 나타나고, 끝나면 칸이 접히는 만큼 흐려진다
    final shownAt = widget.mode == RefreshIndicatorMode.done ? widget.extent : AppSpace.s32;
    final indicator = Opacity(
      opacity: (widget.pulled / shownAt).clamp(0.0, 1.0),
      // 더 당겨도 점은 처음 자리에 머문다
      child: OverflowBox(
        alignment: Alignment.topCenter,
        minHeight: widget.extent,
        maxHeight: widget.extent,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s16),
            child: AnimatedBuilder(
              animation: _wave,
              builder: (_, _) => CustomPaint(
                key: _dots,
                size: const Size(_width, _size + _lift * 2),
                painter: _DotsPainter(
                  lit: waving ? 1 : (widget.pulled / widget.trigger).clamp(0.0, 1.0),
                  phase: waving ? _wave.value : null,
                  on: colors.fgBrand,
                  off: colors.strokeWeak,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return waving ? Semantics(label: '새로 불러오고 있어요', liveRegion: true, child: indicator) : indicator;
  }
}

class _DotsPainter extends CustomPainter {
  const _DotsPainter({required this.lit, required this.phase, required this.on, required this.off});

  /// 켜진 정도(0~1). 1이면 다섯 개 모두.
  final double lit;

  /// 물결의 진행(0~1). null이면 물결치지 않는다.
  final double? phase;
  final Color on;
  final Color off;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < _count; i++) {
      final glow = (lit * _count - i).clamp(0.0, 1.0);
      var bump = 0.0;
      if (phase case final phase?) {
        // 점마다 조금씩 늦게 솟았다 내려온다
        final local = (phase - i * 0.09) % 1;
        if (local < 0.6) bump = math.sin(math.pi * local / 0.6);
      }
      canvas.drawCircle(
        Offset(_size / 2 + i * (_size + _gap), size.height / 2 - _lift * bump),
        _size / 2 * (0.7 + 0.3 * glow) * (1 + 0.15 * bump),
        Paint()..color = Color.lerp(off, on, glow)!,
      );
    }
  }

  @override
  bool shouldRepaint(_DotsPainter old) => old.lit != lit || old.phase != phase || old.on != on || old.off != off;
}

/// 빛 한 번. 점 자리에서 화면 끝까지 번진 뒤 [onDone]으로 걷힌다. 누름과 화면 읽기에는 끼지 않는다.
class _Glow extends StatefulWidget {
  const _Glow({required this.center, required this.onDone});

  final Offset center;
  final VoidCallback onDone;

  @override
  State<_Glow> createState() => _GlowState();
}

class _GlowState extends State<_Glow> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: AppMotion.glow)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onDone();
    })
    ..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: CustomPaint(
        size: Size.infinite,
        painter: _GlowPainter(progress: _controller, center: widget.center, color: context.colors.fgBrand),
      ),
    ),
  );
}

class _GlowPainter extends CustomPainter {
  _GlowPainter({required this.progress, required this.center, required this.color}) : super(repaint: progress);

  final Animation<double> progress;
  final Offset center;
  final Color color;

  // 가장 진해지는 때, 가장 밝은 앞머리 고리의 자리
  static const _peak = 0.12;
  static const _front = 0.88;

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.value;
    if (t <= 0 || t >= 1) return;
    final reach = [
      Offset.zero,
      size.topRight(Offset.zero),
      size.bottomLeft(Offset.zero),
      size.bottomRight(Offset.zero),
    ].map((corner) => (corner - center).distance).reduce(math.max);
    const start = _width / 2;
    final radius = start + (reach / _front - start) * AppMotion.enter.transform(t);
    // 금방 진해진 뒤 끝에 닿을 때까지 버티다 마지막에 옅어진다
    final strength = t < _peak ? t / _peak : 1 - math.pow((t - _peak) / (1 - _peak), 3).toDouble();
    final inner = color.withValues(alpha: 0.12 * strength);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = RadialGradient(
          colors: [
            inner,
            inner,
            color.withValues(alpha: 0.32 * strength),
            color.withValues(alpha: 0),
          ],
          stops: const [0, 0.55, _front, 1],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  @override
  bool shouldRepaint(_GlowPainter old) => old.center != center || old.color != color;
}
