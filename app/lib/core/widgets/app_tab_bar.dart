import 'package:flutter/material.dart';

import '../theme/app_font.dart';
import '../theme/app_space.dart';
import '../theme/app_colors.dart';
import 'app_svg.dart';

typedef AppTab = ({String label, String icon});

/// 하단 탭. 홈처럼 탭에 없는 화면이면 [currentIndex]가 null이고 아무 탭도 켜지지 않는다.
class AppTabBar extends StatelessWidget {
  const AppTabBar({super.key, required this.tabs, required this.currentIndex, required this.onTap});

  final List<AppTab> tabs;
  final int? currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.bgDefault,
      shape: Border(top: BorderSide(color: colors.strokeWeak)),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (final (index, tab) in tabs.indexed)
              Expanded(
                child: _TabItem(tab: tab, selected: index == currentIndex, onTap: () => onTap(index)),
              ),
          ],
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({required this.tab, required this.selected, required this.onTap});

  final AppTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? context.colors.fgBrand : context.colors.fgSubtle;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        // 탭은 누르는 즉시 바뀌고 물결 효과도 남기지 않는다
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpace.s4,
            children: [
              AppSvg(tab.icon, height: 24, color: color),
              Text(
                tab.label,
                maxLines: 1,
                // 다섯 칸이라 더 키우면 이름이 잘린다
                textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
                style: Theme.of(context).textTheme.labelSmall
                    ?.copyWith(color: color, fontWeight: selected ? AppFont.bold : AppFont.regular),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
