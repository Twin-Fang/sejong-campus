import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_scroll_tabs.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../domain/entities/market_item.dart';
import '../market_look.dart';
import 'market_parts.dart';

const _searchPath = 'M10.5 4a6.5 6.5 0 1 0 0 13a6.5 6.5 0 1 0 0-13M15.5 15.5 20 20';
const _clearPath = 'M7 7l10 10M17 7L7 17';

/// 목록의 머리줄. 이름과 돋보기, 종류 칩, 중고거래의 분류가 있다.
/// 내리면([isHidden]) 위로 올라가고 돋보기만 동그란 단추로 남는다. 자리는 그대로 차지해 목록이 튀지 않는다.
class MarketHeader extends StatelessWidget {
  const MarketHeader({
    super.key,
    required this.isHidden,
    required this.type,
    required this.category,
    required this.onType,
    required this.onCategory,
    required this.field,
    required this.onFind,
  });

  final ValueNotifier<bool> isHidden;

  /// null이면 전체다.
  final MarketType? type;
  final ItemCategory? category;
  final ValueChanged<MarketType?> onType;
  final ValueChanged<ItemCategory?> onCategory;

  /// 찾는 동안 이름 자리에 놓는 칸. 찾지 않으면 null이다.
  final Widget? field;
  final VoidCallback onFind;

  @override
  Widget build(BuildContext context) => SliverPersistentHeader(
    pinned: true,
    delegate: _Delegate(
      height:
          MediaQuery.paddingOf(context).top +
          MarketSize.bar +
          _chipsHeight(context) +
          (type == MarketType.usedGoods ? _categoriesHeight(context) : 0),
      child: ValueListenableBuilder(
        valueListenable: isHidden,
        // 화면 낭독기를 쓰면 늘 닿을 수 있게 둔다
        builder: (context, hidden, _) =>
            _bar(context, hidden && field == null && !MediaQuery.accessibleNavigationOf(context)),
      ),
    ),
  );

  // 누르는 칸이 44라 칩의 위아래로 이미 비어 있다
  static double _chipsHeight(BuildContext context) {
    final chip = MarketChip.heightOf(context);
    return AppSpace.s16 + chip;
  }

  static double _categoriesHeight(BuildContext context) =>
      MarketSize.categories + MediaQuery.textScalerOf(context).scale(20) - 20;

  Widget _bar(BuildContext context, bool hidden) {
    final colors = context.colors;
    final duration = AppMotion.of(context, AppMotion.fast);
    return Stack(
      children: [
        Positioned.fill(
          child: AnimatedSlide(
            offset: Offset(0, hidden ? -1 : 0),
            duration: duration,
            curve: AppMotion.enter,
            child: Material(
              color: colors.bgDefault,
              child: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: MarketSize.bar,
                      child: Padding(
                        padding: const EdgeInsets.only(left: MarketSize.side),
                        child:
                            field ??
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Semantics(
                                header: true,
                                child: MediaQuery.withClampedTextScaling(
                                  maxScaleFactor: 1.6,
                                  child: Text('장터', style: MarketText.pageTitle),
                                ),
                              ),
                            ),
                      ),
                    ),
                    SizedBox(height: _chipsHeight(context), child: _types()),
                    if (type == MarketType.usedGoods)
                      SizedBox(
                        height: _categoriesHeight(context),
                        child: AppScrollTabs<ItemCategory?>(
                          options: [(null, '전체'), for (final each in ItemCategory.values) (each, each.label)],
                          selected: category,
                          onSelect: onCategory,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (field == null)
          Positioned(
            top: MediaQuery.paddingOf(context).top + (MarketSize.bar - MarketSize.searchCircle) / 2,
            right: AppSpace.s14,
            child: AnimatedContainer(
              duration: duration,
              width: MarketSize.searchCircle,
              height: MarketSize.searchCircle,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.bgFloating.withValues(alpha: hidden ? .92 : 0),
                boxShadow: [if (hidden) BoxShadow(color: colors.shadow, blurRadius: 8, offset: const Offset(0, 1))],
              ),
              child: IconButton(tooltip: '찾기', onPressed: onFind, icon: const LineIcon(_searchPath)),
            ),
          ),
      ],
    );
  }

  Widget _types() => Align(
    alignment: Alignment.centerLeft,
    child: SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: MarketSize.side),
      child: Row(
        spacing: MarketSize.chipGap,
        children: [
          for (final each in [null, ...MarketType.values])
            MarketChip(label: each?.label ?? '전체', selected: type == each, onTap: () => onType(each)),
        ],
      ),
    ),
  );
}

/// 머리줄 자리에 열리는 찾기 칸과 "닫기".
class MarketSearchField extends StatelessWidget {
  const MarketSearchField({
    super.key,
    required this.controller,
    required this.focus,
    required this.onSearch,
    required this.onClear,
    required this.onClose,
  });

  final TextEditingController controller;
  final FocusNode focus;
  final ValueChanged<String> onSearch;
  final VoidCallback onClear;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // 머리줄의 높이가 정해져 있어 더 키우면 글자가 잘린다
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.4,
      child: Row(
        children: [
          Expanded(
            child: ListenableBuilder(
              listenable: controller,
              builder: (context, _) => TextField(
                controller: controller,
                focusNode: focus,
                autocorrect: false,
                textInputAction: TextInputAction.search,
                textAlignVertical: TextAlignVertical.center,
                style: MarketText.field,
                onSubmitted: onSearch,
                decoration: InputDecoration(
                  isDense: true,
                  hintText: '물건이나 할 일로 찾아보세요',
                  hintMaxLines: 1,
                  hintStyle: MarketText.hint,
                  filled: true,
                  fillColor: colors.bgNeutralWeak,
                  contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: AppSpace.s10),
                  border: const OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(MarketSize.dockRadius)),
                    borderSide: BorderSide.none,
                  ),
                  suffixIconConstraints: const BoxConstraints.tightFor(
                    width: MarketSize.touch,
                    height: MarketSize.touch,
                  ),
                  suffixIcon: controller.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: '찾는 말 지우기',
                          onPressed: onClear,
                          icon: LineIcon(_clearPath, size: 20, color: colors.fgSubtle),
                        ),
                ),
              ),
            ),
          ),
          TextButton(
            onPressed: onClose,
            style: TextButton.styleFrom(
              minimumSize: const Size.square(MarketSize.touch),
              padding: const EdgeInsets.symmetric(horizontal: MarketSize.side),
              textStyle: MarketText.name,
              foregroundColor: colors.fgNeutral,
            ),
            child: const Text('닫기'),
          ),
        ],
      ),
    );
  }
}

class _Delegate extends SliverPersistentHeaderDelegate {
  const _Delegate({required this.height, required this.child});

  final double height;
  final Widget child;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => child;

  @override
  bool shouldRebuild(_Delegate old) => true;
}
