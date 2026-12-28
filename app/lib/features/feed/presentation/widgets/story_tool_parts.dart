import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/widgets/line_icon.dart';
import '../feed_tone.dart';
import '../story_art.dart';

/// 사진 위의 글이 밝은 사진에서도 읽히게 하는 그림자.
const _shadow = [Shadow(color: Color(0xB3000000), blurRadius: 6)];

/// 큰 글자에서도 사진과 도구의 자리를 남기는 가장 큰 배율.
const storyMaxTextScale = 1.4;

/// 도구의 "완료", "닫기", "되돌리기".
class StoryAct extends StatelessWidget {
  const StoryAct(this.label, {super.key, required this.onTap, this.isMain = false, this.maxScale = storyMaxTextScale});

  final String label;
  final VoidCallback onTap;

  /// 오른쪽의 굵은 단추.
  final bool isMain;
  final double maxScale;

  @override
  Widget build(BuildContext context) => Align(
    alignment: isMain ? Alignment.topRight : Alignment.topLeft,
    child: Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Text(
                label,
                textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: maxScale),
                style: (isMain ? FeedText.s14.copyWith(fontWeight: FontWeight.w700) : FeedText.s14.medium)
                    .tint(AppColors.onSolid)
                    .copyWith(shadows: _shadow),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// 사진 위에 잠깐 알리는 글.
class StoryHint extends StatelessWidget {
  const StoryHint(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Semantics(
      liveRegion: true,
      child: Text(
        text,
        textAlign: TextAlign.center,
        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: storyMaxTextScale),
        style: FeedText.s14.strong.tint(AppColors.onSolid).copyWith(shadows: _shadow),
      ),
    ),
  );
}

/// 왼쪽 끝에 반쯤 숨은 크기 막대. 위로 갈수록 크고, 만지는 동안 나온다. 화면 왼쪽 끝에 붙여 둔다.
class StorySlider extends StatefulWidget {
  const StorySlider({
    super.key,
    required this.label,
    required this.min,
    required this.max,
    required this.value,
    required this.onChanged,
    this.height = 264,
  });

  final String label;
  final double min;
  final double max;
  final double value;
  final ValueChanged<double> onChanged;
  final double height;

  @override
  State<StorySlider> createState() => _StorySliderState();
}

class _StorySliderState extends State<StorySlider> {
  static const _knob = 27.0;
  bool _isHeld = false;

  void _to(double y) {
    final portion = 1 - ((y - _knob / 2) / (widget.height - _knob)).clamp(0, 1);
    widget.onChanged(widget.min + (widget.max - widget.min) * portion);
  }

  void _hold(bool isHeld) => setState(() => _isHeld = isHeld);

  @override
  Widget build(BuildContext context) {
    final StorySlider(:min, :max, :value, :height, :onChanged) = widget;
    final portion = ((value - min) / (max - min)).clamp(.0, 1.0), step = (max - min) / 10;
    String percent(double value) => '${((value - min) / (max - min) * 100).round()}%';
    final more = (value + step).clamp(min, max).toDouble(), less = (value - step).clamp(min, max).toDouble();
    return Semantics(
      slider: true,
      label: widget.label,
      value: percent(value),
      increasedValue: percent(more),
      decreasedValue: percent(less),
      onIncrease: () => onChanged(more),
      onDecrease: () => onChanged(less),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragDown: (drag) {
          _hold(true);
          _to(drag.localPosition.dy);
        },
        onVerticalDragUpdate: (drag) => _to(drag.localPosition.dy),
        onVerticalDragEnd: (_) => _hold(false),
        onVerticalDragCancel: () => _hold(false),
        child: SizedBox(
          width: _isHeld ? 60 : 32,
          height: height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              AnimatedPositioned(
                duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : AppMotion.fast,
                left: _isHeld ? 10 : -14,
                top: 0,
                bottom: 0,
                width: 44,
                child: Stack(
                  alignment: Alignment.topCenter,
                  children: [
                    const Positioned.fill(child: CustomPaint(painter: _SliderTrack())),
                    Positioned(
                      top: (height - _knob) * (1 - portion),
                      child: Container(
                        width: _knob,
                        height: _knob,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.onSolid,
                          boxShadow: [BoxShadow(color: Color(0x4D000000), offset: Offset(0, 1), blurRadius: 4)],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 위가 넓고 아래가 좁은 막대.
class _SliderTrack extends CustomPainter {
  const _SliderTrack();

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.width / 2;
    canvas.drawPath(
      Path()..addPolygon([
        Offset(middle - 8, 0),
        Offset(middle + 8, 0),
        Offset(middle + 1.3, size.height),
        Offset(middle - 1.3, size.height),
      ], true),
      Paint()..color = AppColors.onSolid.withValues(alpha: .35),
    );
  }

  @override
  bool shouldRepaint(_SliderTrack old) => false;
}

/// 무지개 색 동그라미. 색을 고르거나 바꾸는 단추에 쓴다.
class StoryWheel extends StatelessWidget {
  const StoryWheel({super.key});

  @override
  Widget build(BuildContext context) => Container(
    width: 24,
    height: 24,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: AppColors.onSolid, width: 2),
      gradient: const SweepGradient(
        transform: GradientRotation(-1.5708),
        colors: [
          Color(0xFFFF3B30),
          Color(0xFFFF9500),
          Color(0xFFFFE500),
          Color(0xFF34C759),
          Color(0xFF00C7FF),
          Color(0xFF0066FF),
          Color(0xFFAF52DE),
          Color(0xFFFF2D8E),
          Color(0xFFFF3B30),
        ],
      ),
    ),
  );
}

/// 옆으로 넘기는 줄의 쪽을 알리는 점.
class StoryPageDots extends StatelessWidget {
  const StoryPageDots({super.key, required this.count, required this.page});

  final int count;
  final int page;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 10,
      children: [
        for (var index = 0; index < count; index++)
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: index == page ? AppColors.onSolid : const Color(0xFF737373),
            ),
          ),
      ],
    ),
  );
}

/// 스포이트와 색 아홉 개씩 세 쪽.
class StoryPalette extends StatefulWidget {
  const StoryPalette({
    super.key,
    required this.value,
    required this.onPicked,
    required this.onDropper,
    this.isRound = false,
  });

  final Color? value;
  final ValueChanged<Color> onPicked;
  final VoidCallback onDropper;

  /// 색 칸이 동그라미다.
  final bool isRound;

  @override
  State<StoryPalette> createState() => _StoryPaletteState();
}

class _StoryPaletteState extends State<StoryPalette> {
  int _page = 0;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 52,
    child: Column(
      children: [
        SizedBox(
          height: 38,
          child: Row(
            children: [
              Semantics(
                button: true,
                label: '사진에서 색 고르기',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onDropper,
                  child: Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.onSolid),
                    child: const LineIcon(FeedGlyph.dropper, size: 20, color: FeedTone.ink),
                  ),
                ),
              ),
              const SizedBox(width: 7.5),
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 315),
                  child: PageView(
                    onPageChanged: (page) => setState(() => _page = page),
                    children: [
                      for (final colors in storyColors)
                        Row(children: [for (final color in colors) Expanded(child: _swatch(color))]),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        StoryPageDots(count: storyColors.length, page: _page),
      ],
    ),
  );

  Widget _swatch(StoryColor color) {
    final isPicked = color.$1 == widget.value, corner = widget.isRound ? 13.0 : 7.0;
    return Semantics(
      button: true,
      selected: isPicked,
      label: color.$2,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          AppHaptics.select();
          widget.onPicked(color.$1);
        },
        child: Center(
          child: Container(
            width: 32,
            height: 32,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(corner + 3),
              border: isPicked ? Border.all(color: const Color(0xFF6D80FF), width: 2) : null,
            ),
            // 테두리가 생겨도 안의 칸은 그대로다
            child: OverflowBox(
              maxWidth: 26,
              maxHeight: 26,
              child: Container(
                decoration: BoxDecoration(
                  color: color.$1,
                  borderRadius: BorderRadius.circular(corner),
                  border: Border.all(color: AppColors.onSolid, width: 2),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

typedef StoryOption<T> = ({T value, String label, Widget Function(bool isPicked) builder});

/// 옆으로 미는 목록. 누르거나 밀어서 가운데에 온 것이 골라진다.
class StoryCarousel<T> extends StatefulWidget {
  const StoryCarousel({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    required this.gap,
  });

  final List<StoryOption<T>> options;
  final T value;
  final ValueChanged<T> onChanged;
  final double gap;

  @override
  State<StoryCarousel<T>> createState() => _StoryCarouselState<T>();
}

class _StoryCarouselState<T> extends State<StoryCarousel<T>> {
  /// 튕긴 속도로 더 가는 시간(초).
  static const _glide = .2;

  final _scroll = ScrollController();
  late final _keys = {for (final option in widget.options) option.value: GlobalKey()};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _center(isJump: true));
  }

  @override
  void didUpdateWidget(StoryCarousel<T> old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) WidgetsBinding.instance.addPostFrameCallback((_) => _center());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _center({bool isJump = false}) {
    if (!mounted) return;
    Scrollable.ensureVisible(
      _keys[widget.value]!.currentContext!,
      alignment: .5,
      duration: isJump || MediaQuery.disableAnimationsOf(context) ? Duration.zero : AppMotion.fast,
      curve: Curves.easeOut,
    );
  }

  /// 가운데에서 오른쪽으로 떨어진 거리.
  double _away(T value) {
    final box = _keys[value]!.currentContext!.findRenderObject()! as RenderBox;
    final list = context.findRenderObject()! as RenderBox;
    return box.localToGlobal(box.size.center(Offset.zero), ancestor: list).dx - list.size.width / 2;
  }

  /// 목록을 [moved]만큼 더 밀었을 때 가운데에 가장 가까운 것.
  T _nearest(double moved) => _keys.keys.reduce((a, b) => (_away(a) - moved).abs() <= (_away(b) - moved).abs() ? a : b);

  bool _onEnd(ScrollEndNotification end) {
    // 튕긴 만큼 더 가서 멈춘다
    final moved = -(end.dragDetails?.primaryVelocity ?? 0) * _glide;
    // 밀던 것이 끝난 뒤에 자리를 맞춘다. 끝난 다음에는 새로 그릴 화면이 없을 수 있다
    WidgetsBinding.instance.scheduleFrame();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final near = _nearest(moved);
      if (near != widget.value) {
        AppHaptics.select();
        widget.onChanged(near);
      } else if (_away(near).abs() > 1) {
        _center();
      }
    });
    return false;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, box) => NotificationListener<ScrollEndNotification>(
      onNotification: _onEnd,
      child: SingleChildScrollView(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        physics: const _HeldPhysics(),
        padding: EdgeInsets.symmetric(horizontal: box.maxWidth / 2),
        child: Row(
          spacing: widget.gap,
          children: [
            for (final option in widget.options)
              Semantics(
                key: _keys[option.value],
                button: true,
                selected: option.value == widget.value,
                label: option.label,
                excludeSemantics: true,
                onTap: () => widget.onChanged(option.value),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    AppHaptics.select();
                    widget.onChanged(option.value);
                  },
                  child: option.builder(option.value == widget.value),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// 손을 떼면 그 자리에서 멈춘다. 멈출 자리는 목록이 정한다.
class _HeldPhysics extends ScrollPhysics {
  const _HeldPhysics({super.parent});

  @override
  _HeldPhysics applyTo(ScrollPhysics? ancestor) => _HeldPhysics(parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) => null;
}

/// 사진을 눌러 그 자리의 색을 고른다. 누른 채 옮기면 색이 따라 바뀐다.
class StoryColorPicker extends StatefulWidget {
  const StoryColorPicker({super.key, required this.photo, required this.art, required this.onPicked});

  final StoryPhoto photo;
  final StoryArt art;
  final ValueChanged<Color> onPicked;

  @override
  State<StoryColorPicker> createState() => _StoryColorPickerState();
}

class _StoryColorPickerState extends State<StoryColorPicker> {
  static const _shrink = .25;
  late final Future<ByteData> _pixels = _read();
  Offset? _spot;
  Color? _color;

  Future<ByteData> _read() async {
    final image = await composeStory(widget.photo, widget.art, scale: _shrink);
    final pixels = (await image.toByteData())!;
    image.dispose();
    return pixels;
  }

  Future<void> _look(Offset spot) async {
    final box = context.size!;
    final pixels = await _pixels;
    final width = (storySize.width * _shrink).round(), height = (storySize.height * _shrink).round();
    final x = (spot.dx / box.width * width).floor().clamp(0, width - 1);
    final y = (spot.dy / box.height * height).floor().clamp(0, height - 1);
    final at = (y * width + x) * 4;
    if (!mounted) return;
    setState(() {
      _spot = Offset(spot.dx.clamp(0, box.width), spot.dy.clamp(0, box.height));
      _color = Color.fromARGB(255, pixels.getUint8(at), pixels.getUint8(at + 1), pixels.getUint8(at + 2));
    });
  }

  Future<void> _pick() async {
    await _pixels;
    if (mounted) widget.onPicked(_color!);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onPanDown: (drag) => _look(drag.localPosition),
    onPanUpdate: (drag) => _look(drag.localPosition),
    onPanEnd: (_) => _pick(),
    onTapUp: (_) => _pick(),
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        if (_spot case final spot?)
          Positioned(
            left: spot.dx - 28,
            top: max(0, spot.dy - 90),
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _color,
                border: Border.all(color: AppColors.onSolid, width: 4),
                boxShadow: const [BoxShadow(color: Color(0x66000000), offset: Offset(0, 2), blurRadius: 10)],
              ),
            ),
          )
        else
          const Positioned(top: 62, left: 0, right: 0, child: StoryHint('사진에서 고를 색을 눌러 주세요')),
      ],
    ),
  );
}
