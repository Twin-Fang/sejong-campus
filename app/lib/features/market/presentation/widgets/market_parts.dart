import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/press_scale.dart';
import '../../domain/entities/market_item.dart';
import '../market_labels.dart';
import '../market_look.dart';

/// 채운 알약 칩. 보이는 높이는 [height]이고 누르는 칸은 44 이상이다.
class MarketChip extends StatelessWidget {
  const MarketChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.height = MarketSize.chip,
    this.color,
    this.outlined = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final double height;

  /// 고르지 않았을 때의 바탕. 없으면 옅은 회색이다.
  final Color? color;

  /// 고르지 않았으면 바탕 없이 테두리만 둔다.
  final bool outlined;

  /// 글자를 키우면 칩도 함께 높아진다. 머리줄이 이 높이로 자리를 비운다.
  static double heightOf(BuildContext context, [double height = MarketSize.chip]) =>
      height + MediaQuery.textScalerOf(context).scale(20) - 20;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final shown = heightOf(context, height);
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          AppHaptics.select();
          onTap();
        },
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: ((MarketSize.touch - shown) / 2).clamp(0, double.infinity)),
          child: PressScale(
            child: Container(
              height: shown,
              padding: const EdgeInsets.symmetric(horizontal: MarketSize.fieldPad),
              decoration: ShapeDecoration(
                color: selected ? colors.fgNeutral : (outlined ? colors.bgDefault : color ?? colors.bgNeutralWeak),
                shape: StadiumBorder(
                  side: outlined && !selected ? BorderSide(color: colors.strokeWeak) : BorderSide.none,
                ),
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  maxLines: 1,
                  style: MarketText.chip.copyWith(color: selected ? AppColors.onSolid : null),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 받지 않는 글의 띠. 아직 거래할 수 있는 예약 중만 옅다.
class StateBadge extends StatelessWidget {
  const StateBadge(this.item, {super.key});

  final MarketItem item;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
    decoration: BoxDecoration(
      color: item.closed ? context.colors.fgMuted : context.colors.bgNeutralWeak,
      borderRadius: BorderRadius.circular(MarketSize.badgeRadius),
    ),
    child: Text(
      item.badgeText!,
      style: MarketText.badge.copyWith(color: item.closed ? null : context.colors.fgNeutral),
    ),
  );
}

/// 띠와 금액의 줄. 공동구매는 "1명에", 심부름은 "사례금"을 앞에 적는다.
class PriceLine extends StatelessWidget {
  const PriceLine(this.item, {super.key, this.badge = true, this.large = false, this.style});

  final MarketItem item;
  final bool badge;

  /// 글 보기의 큰 금액.
  final bool large;

  /// 없으면 목록의 금액 글자다.
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 5,
    children: [
      if (badge && item.badgeText != null) StateBadge(item),
      Text.rich(
        TextSpan(
          text: item.priceNote == null ? null : '${item.priceNote} ',
          style: large ? MarketText.costNote : MarketText.priceNote,
          children: [TextSpan(text: item.priceText, style: large ? MarketText.cost : style ?? MarketText.price)],
        ),
      ),
    ],
  );
}

/// 화면 아래의 단추. [quiet]면 곁에 두는 회색 단추라 글자만큼만 차지한다.
class MarketButton extends StatelessWidget {
  const MarketButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.quiet = false,
    this.radius = MarketSize.dockRadius,
    this.style,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool quiet;
  final double radius;

  /// 없으면 글 보기의 단추 글자다.
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return PressScale(
      enabled: onPressed != null,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          minimumSize: const Size(MarketSize.touch, MarketSize.button),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
          textStyle: style ?? (quiet ? MarketText.dockSide : MarketText.dock),
          backgroundColor: quiet ? colors.bgNeutralWeak : colors.fgBrand,
          foregroundColor: quiet ? colors.fgNeutral : AppColors.onSolid,
          disabledBackgroundColor: colors.bgNeutralWeak,
          disabledForegroundColor: colors.fgSubtle,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
        ),
        child: Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}

/// 화면 아래에 붙은 단추의 자리.
class MarketDock extends StatelessWidget {
  const MarketDock({super.key, required this.child, this.line = true, this.left = MarketSize.side});

  final Widget child;

  /// 위에 얇은 선을 둔다.
  final bool line;

  /// 왼쪽 여백. 하트가 앞에 있으면 누르는 칸이 넓은 만큼 줄인다.
  final double left;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: context.colors.bgDefault,
      border: line ? Border(top: BorderSide(color: context.colors.strokeWeak)) : null,
    ),
    child: SafeArea(
      top: false,
      child: Padding(padding: EdgeInsets.fromLTRB(left, AppSpace.s12, MarketSize.side, AppSpace.s8), child: child),
    ),
  );
}
