import 'package:flutter/material.dart';

import '../theme/app_font.dart';
import '../theme/app_space.dart';
import '../theme/app_colors.dart';
import 'app_svg.dart';

typedef AppTab = ({String label, String icon});

/// 하단 탭. 가운데 한 칸은 검색 단추(SearchButton) 자리로 비워 둔다.
class AppTabBar extends StatelessWidget {
  const AppTabBar({super.key, required this.tabs, required this.currentIndex, required this.onTap});

  /// 화면 아래 여백을 뺀 탭 줄의 높이와, 탭 줄 아래에서 검색 단추 아래까지의 거리.
  static const height = 64.0;
  static const searchBottom = 16.0;

  final List<AppTab> tabs;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Material(
      color: colors.bgDefault,
      shape: Border(top: BorderSide(color: colors.strokeWeak)),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: height,
          child: Row(
            children: [
              for (final (index, tab) in tabs.indexed) ...[
                if (index == tabs.length ~/ 2) const Spacer(),
                Expanded(
                  child: _TabItem(tab: tab, selected: index == currentIndex, onTap: () => onTap(index)),
                ),
              ],
            ],
          ),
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
          padding: const EdgeInsets.only(top: AppSpace.s8),
          child: Column(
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
