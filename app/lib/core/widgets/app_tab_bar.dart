import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../theme/app_colors.dart';
import '../theme/app_font.dart';
import '../theme/app_motion.dart';
import '../theme/app_space.dart';
import 'app_svg.dart';
import 'line_icon.dart';

/// [path]가 같은 칸은 두 메뉴가 바뀔 때 새 자리로 옮겨 간다. [hasBadge]면 그림 옆에 점을 찍는다.
typedef AppTab = ({String label, String icon, String path, bool hasBadge});

/// 알약이 옮겨 간 거리와 두 단추의 크기.
typedef _Shape = ({double left, double back, double search});

const _backPath = 'M19 12H5M11 6l-6 6 6 6';

// 유리 메뉴의 기본 자리(옆 21, 아래 20, 높이 62)에 둥근 단추를 맞춘다
const _side = 21.0;
const _bottom = 20.0;
const _button = 62.0;
const _barHeight = _bottom * 2 + _button;
const _tabInset = 4.0;

/// 둥근 단추와 그 사이. 메뉴는 폭을 그대로 두고 이만큼 옆으로 옮긴다.
const _shift = _button + AppSpace.s8;
const _tabIcon = 24.0;
const _buttonIcon = 28.0;

/// 화면 위에 떠 있는 유리 하단 메뉴. 고른 자리는 유리 방울이 되어 손가락을 따라 옮겨 간다.
/// [onBack]이 있으면 왼쪽에 둥근 ←가 있고, 없으면 오른쪽에 둥근 질문 단추가 있다. 다른 메뉴로 바뀌면 그 사이를 옮겨 간다.
/// 내용이 메뉴 뒤로 지나가게 Scaffold에 extendBody를 켜고, 화면은 MediaQuery의 아래 여백만큼 끝을 비운다.
class AppTabBar extends StatefulWidget {
  const AppTabBar({
    super.key,
    required this.tabs,
    required this.currentIndex,
    required this.onTap,
    this.onBack,
    this.onSearch,
  });

  final List<AppTab> tabs;
  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback? onBack;

  /// 질문 단추의 가운데 자리를 준다. 여기서 물방울이 퍼진다.
  final ValueChanged<Offset>? onSearch;

  @override
  State<AppTabBar> createState() => _AppTabBarState();
}

class _AppTabBarState extends State<AppTabBar> with TickerProviderStateMixin {
  final _searchIcon = GlobalKey();
  late final _change = AnimationController(vsync: this, value: 1);

  // 끝 상태(1)에서 시작해 처음 보일 때는 움직이지 않는다
  late final _select = AnimationController(vsync: this, duration: AppMotion.select, value: 1);
  late final _ask = AnimationController(vsync: this, duration: AppMotion.select, value: 1);

  /// 바뀌기 전의 메뉴.
  List<AppTab> _old = const [];
  int _oldIndex = 0;

  /// 마지막으로 그린 자리와 크기, 그리고 바뀌기 시작한 때의 것. 움직이는 도중에 또 바뀌면 거기서 이어 간다.
  /// 다른 화면에 덮여 아직 그리지 않았으면 지금 있을 자리다.
  late _Shape _shown = _shape;
  late _Shape _from;

  bool get _hasBack => widget.onBack != null;

  double get _ms => _change.value * AppMotion.normal.inMilliseconds;
  double _between(double from, double to) => ((_ms - from) / (to - from)).clamp(0, 1);

  /// 새 단추는 앞 칸이 사라진 뒤에 커지고, 없어질 단추는 먼저 작아진다.
  double _scale(bool shown, double old) =>
      shown ? old + (1 - old) * AppMotion.enter.transform(_between(80, 300)) : old * (1 - _between(0, 120));

  _Shape get _shape {
    final end = _hasBack ? _shift : 0.0;
    if (_change.value == 1) return (left: end, back: _hasBack ? 1 : 0, search: _hasBack ? 0 : 1);
    return (
      left: _from.left + (end - _from.left) * AppMotion.enter.transform(_change.value),
      back: _scale(_hasBack, _from.back),
      search: _scale(!_hasBack, _from.search),
    );
  }

  @override
  void didUpdateWidget(AppTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tabs.first.path == widget.tabs.first.path) {
      if (oldWidget.currentIndex != widget.currentIndex) _play(_select);
      return;
    }
    _old = oldWidget.tabs;
    _oldIndex = oldWidget.currentIndex;
    _from = _shown;
    _change
      ..duration = AppMotion.of(context, AppMotion.normal)
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _change.dispose();
    _select.dispose();
    _ask.dispose();
    super.dispose();
  }

  /// 동작 줄이기를 켰으면 움직이지 않는다.
  Future<void> _play(AnimationController controller) async {
    if (AppMotion.of(context, AppMotion.select) == Duration.zero) return;
    await controller.forward(from: 0);
  }

  Widget _pop(AnimationController controller, double from, Widget child) => ScaleTransition(
    scale: Tween(begin: from, end: 1.0).animate(CurvedAnimation(parent: controller, curve: AppMotion.spring)),
    child: child,
  );

  Future<void> _openSearch() async {
    // 물방울이 단추를 덮기 전에 톡 커지는 것이 보이게 잠깐 기다린다
    if (_ask.isAnimating) return;
    _play(_ask);
    await Future<void>.delayed(AppMotion.of(context, AppMotion.fast));
    if (!mounted) return;
    final box = _searchIcon.currentContext!.findRenderObject()! as RenderBox;
    widget.onSearch?.call(box.localToGlobal(box.size.center(Offset.zero)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final deviceButtons = _deviceButtons(context);
    // 칸이 좁아 더 키우면 이름이 잘린다
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Container(
        height: _barHeight + deviceButtons,
        padding: EdgeInsets.only(bottom: deviceButtons),
        child: LayoutBuilder(
          builder: (_, box) => AnimatedBuilder(
            animation: _change,
            builder: (_, _) {
              final (:left, :back, :search) = _shown = _shape;
              final width = box.maxWidth - _shift;
              // 알약 안에서 칸의 가운데
              double center(int count, int index) =>
                  _side + _tabInset + (width - 2 * (_side + _tabInset)) / count * (index + .5);
              final leaving = 1 - _between(0, 90), coming = _between(90, 270);
              final moved = AppMotion.enter.transform(_change.value);

              final isMoving = _change.value < 1;
              int inNew(AppTab old) => widget.tabs.indexWhere((item) => item.path == old.path);
              Color colorOf(bool isCurrent) => isCurrent ? colors.fgBrand : colors.fgNeutral;

              Widget tab(int index, Color color, {bool isOn = false}) {
                final item = widget.tabs[index];
                // 두 메뉴에 다 있는 칸은 아래에서 따로 옮긴다
                final isCarried = _old.any((old) => old.path == item.path);
                return Opacity(
                  opacity: !isMoving
                      ? 1
                      : isCarried
                      ? 0
                      : coming,
                  child: index == widget.currentIndex
                      ? _pop(_select, AppMotion.selectFrom, _Cell(tab: item, color: color, isOn: isOn))
                      : _Cell(tab: item, color: color, isOn: isOn),
                );
              }

              // 앞 메뉴의 칸. 새 메뉴에도 있으면 새 자리로 옮겨 가고, 없으면 제자리에서 사라진다
              Widget oldTab(int index) {
                final to = inNew(_old[index]);
                final start = center(_old.length, index) + _from.left;
                final end = to < 0 ? start : center(widget.tabs.length, to) + (_hasBack ? _shift : 0);
                final color = colorOf(index == _oldIndex);
                return Positioned(
                  key: ValueKey(_old[index].path),
                  left: start + (end - start) * moved - _button,
                  width: _button * 2,
                  bottom: _bottom,
                  height: _button,
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: to < 0 ? leaving : 1,
                      child: Center(
                        child: _Cell(
                          tab: _old[index],
                          isOn: to < 0 ? index == _oldIndex : to == widget.currentIndex,
                          color: to < 0 ? color : Color.lerp(color, colorOf(to == widget.currentIndex), moved)!,
                        ),
                      ),
                    ),
                  ),
                );
              }

              // 단추가 나타나거나 사라져도 칸과 방울의 상태가 옆 자리로 밀리지 않게 키를 준다
              return Stack(
                children: [
                  // 유리에 투명도를 걸면 흐림이 깨져 단추는 크기만 바꾼다
                  if (back > 0)
                    Positioned(
                      key: const ValueKey('back'),
                      left: _side,
                      bottom: _bottom,
                      child: _RoundButton(
                        label: '뒤로',
                        scale: back,
                        onTap: widget.onBack,
                        icon: LineIcon(_backPath, size: _buttonIcon, color: colors.fgNeutral),
                      ),
                    ),
                  if (search > 0)
                    Positioned(
                      key: const ValueKey('search'),
                      right: _side,
                      bottom: _bottom,
                      child: _RoundButton(
                        label: '질문하기',
                        scale: search,
                        onTap: widget.onSearch == null ? null : _openSearch,
                        icon: SizedBox.square(
                          key: _searchIcon,
                          dimension: _buttonIcon,
                          child: _pop(
                            _ask,
                            AppMotion.askFrom,
                            AppSvg('assets/icons/search.svg', height: _buttonIcon, color: colors.fgBrand),
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    key: const ValueKey('bar'),
                    left: left,
                    bottom: 0,
                    width: width,
                    child: GlassTabBar.bottom(
                      tabs: [
                        for (final (index, item) in widget.tabs.indexed)
                          GlassTab(
                            semanticLabel: item.hasBadge ? '${item.label}, 새 소식 있음' : item.label,
                            icon: tab(index, colors.fgNeutral),
                            activeIcon: tab(index, colors.fgBrand, isOn: true),
                          ),
                      ],
                      selectedIndex: widget.currentIndex,
                      onTabSelected: widget.onTap,
                      quality: GlassQuality.premium,
                    ),
                  ),
                  // 고른 자리의 방울이 옮겨 가는 칸을 가리지 않게 메뉴 위에 그린다
                  if (isMoving)
                    for (var index = 0; index < _old.length; index++) oldTab(index),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// 단추로 쓰는 Android 기기 메뉴의 높이. 몸짓 메뉴와 iOS의 가는 막대는 유리 메뉴와 겹쳐도 되어 0이다.
double _deviceButtons(BuildContext context) {
  // 몸짓 메뉴면 옆 가장자리에도 뒤로 가기 몸짓의 자리가 있다
  final hasButtons =
      defaultTargetPlatform == TargetPlatform.android && MediaQuery.systemGestureInsetsOf(context).left == 0;
  return hasButtons ? MediaQuery.viewPaddingOf(context).bottom : 0;
}

/// 고르면 채운 그림(`_on`)으로 바꾸는 칸. 여기에 없는 그림은 색만 바뀐다.
const _filled = {'home', 'timetable', 'community', 'person', 'feed', 'boards', 'chat', 'clubs', 'market'};

String _asset(String icon, bool isOn) {
  final name = icon.split('/').last.split('.').first;
  return isOn && _filled.contains(name) ? 'assets/icons/${name}_on.svg' : icon;
}

/// 메뉴 한 칸의 그림과 이름.
class _Cell extends StatelessWidget {
  const _Cell({required this.tab, required this.color, required this.isOn});

  final AppTab tab;
  final Color color;
  final bool isOn;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpace.s2,
      children: [
        Badge(
          isLabelVisible: tab.hasBadge,
          smallSize: 8,
          backgroundColor: context.colors.fgBrand,
          child: AppSvg(_asset(tab.icon, isOn), height: _tabIcon, color: color),
        ),
        Text(
          tab.label,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.visible,
          style: TextStyle(fontSize: AppFont.s11, height: 1.2, fontWeight: AppFont.semibold, color: color),
        ),
      ],
    ),
  );
}

/// 메뉴 옆에 따로 떨어진 둥근 유리 단추. 다 커지기 전에는 눌리지 않는다.
class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.label, required this.scale, required this.onTap, required this.icon});

  final String label;
  final double scale;
  final VoidCallback? onTap;
  final Widget icon;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: scale < 1,
    child: Transform.scale(
      scale: scale,
      child: GlassButton(
        label: label,
        icon: icon,
        width: _button,
        height: _button,
        iconSize: _buttonIcon,
        onTap: onTap ?? () {},
        useOwnLayer: true,
        quality: GlassQuality.premium,
        settings: LiquidGlassSettings.ios27Light,
      ),
    ),
  );
}
