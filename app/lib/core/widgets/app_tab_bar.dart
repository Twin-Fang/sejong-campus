import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../theme/app_colors.dart';
import 'app_svg.dart';

/// [isNew]면 그림 오른쪽 위에 점을 찍는다.
typedef AppTab = ({String label, String icon, bool isNew});

const _searchIconSize = 28.0;

/// 화면 위에 떠 있는 유리 하단 메뉴. 고른 자리는 유리 방울이 되어 손가락을 따라 옮겨 가고, 질문은 오른쪽의 둥근 단추다.
/// 내용이 메뉴 뒤로 지나가게 Scaffold에 extendBody를 켜고, 화면은 MediaQuery의 아래 여백만큼 끝을 비운다.
class AppTabBar extends StatefulWidget {
  const AppTabBar({super.key, required this.tabs, required this.currentIndex, required this.onTap, this.onSearch});

  final List<AppTab> tabs;
  final int currentIndex;
  final ValueChanged<int> onTap;

  /// 질문 단추의 가운데 자리를 준다. 여기서 물방울이 퍼진다. 없으면 질문 단추를 놓지 않는다.
  final ValueChanged<Offset>? onSearch;

  @override
  State<AppTabBar> createState() => _AppTabBarState();
}

class _AppTabBarState extends State<AppTabBar> {
  final _searchIcon = GlobalKey();

  void _search(ValueChanged<Offset> onSearch) {
    final box = _searchIcon.currentContext!.findRenderObject()! as RenderBox;
    onSearch(box.localToGlobal(box.size.center(Offset.zero)));
  }

  Widget _icon(AppTab tab, Color color) => Badge(
    isLabelVisible: tab.isNew,
    smallSize: 9,
    backgroundColor: context.colors.fgBrand,
    child: AppSvg(tab.icon, height: 24, color: color),
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // 칸이 좁아 더 키우면 이름이 잘린다
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: GlassTabBar.minimizable(
        tabs: [
          for (final tab in widget.tabs)
            GlassTab(
              label: tab.label,
              semanticLabel: tab.isNew ? '${tab.label}, 새 소식 있음' : null,
              icon: _icon(tab, colors.fgNeutral),
              activeIcon: _icon(tab, colors.fgBrand),
            ),
        ],
        selectedIndex: widget.currentIndex,
        onTabSelected: widget.onTap,
        selectedIconColor: colors.fgBrand,
        selectedLabelColor: colors.fgBrand,
        unselectedIconColor: colors.fgNeutral,
        unselectedLabelColor: colors.fgNeutral,
        quality: GlassQuality.premium,
        trailingButton: switch (widget.onSearch) {
          null => null,
          final onSearch => GlassTabBarTrailingButton(
            label: '질문하기',
            onTap: () => _search(onSearch),
            icon: SizedBox.square(
              key: _searchIcon,
              dimension: _searchIconSize,
              child: AppSvg('assets/icons/search.svg', height: _searchIconSize, color: colors.fgBrand),
            ),
          ),
        },
      ),
    );
  }
}
