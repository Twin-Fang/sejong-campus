import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_font.dart';
import '../theme/app_haptics.dart';
import '../theme/app_motion.dart';
import '../theme/app_space.dart';

/// 한 화면에 다 들어가지 않아 옆으로 미는 탭. 모양은 AppLineTabs와 같고, 고른 탭이 늘 보이게 옮겨 준다.
class AppScrollTabs<T> extends StatefulWidget {
  const AppScrollTabs({super.key, required this.options, required this.selected, required this.onSelect});

  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onSelect;

  @override
  State<AppScrollTabs<T>> createState() => _AppScrollTabsState<T>();
}

class _AppScrollTabsState<T> extends State<AppScrollTabs<T>> {
  final _selectedKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _showSelected(Duration.zero));
  }

  @override
  void didUpdateWidget(AppScrollTabs<T> old) {
    super.didUpdateWidget(old);
    if (old.selected == widget.selected) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _showSelected(AppMotion.of(context, AppMotion.normal));
    });
  }

  void _showSelected(Duration duration) {
    final tab = _selectedKey.currentContext;
    if (tab == null) return;
    // 바깥의 목록까지 움직이지 않게 이 줄만 옮긴다
    Scrollable.of(tab).position.ensureVisible(tab.findRenderObject()!, alignment: .5, duration: duration);
  }

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: Border(bottom: BorderSide(color: context.colors.strokeWeak)),
    ),
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10),
      child: Row(children: [for (final (value, label) in widget.options) _tab(value, label)]),
    ),
  );

  Widget _tab(T value, String label) {
    final colors = context.colors;
    final isSelected = value == widget.selected;
    return Semantics(
      key: isSelected ? _selectedKey : null,
      button: true,
      selected: isSelected,
      child: InkWell(
        onTap: () {
          if (isSelected) return;
          AppHaptics.select();
          widget.onSelect(value);
        },
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: isSelected ? colors.fgNeutral : Colors.transparent, width: 2)),
            ),
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(fontSize: AppFont.s15, color: isSelected ? colors.fgNeutral : colors.fgSubtle),
            ),
          ),
        ),
      ),
    );
  }
}
