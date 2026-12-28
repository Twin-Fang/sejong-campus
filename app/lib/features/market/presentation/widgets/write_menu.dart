import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/press_scale.dart';
import '../../domain/entities/market_item.dart';
import '../market_labels.dart';
import '../market_look.dart';

const _plusPath = 'M12 5v14M5 12h14';

/// 화면에 떠 있는 글쓰기 단추. 내리면([isSmall]) 동그랗게 줄고, 누르면 종류를 고르는 메뉴가 열린다.
class WriteButton extends StatefulWidget {
  const WriteButton({super.key, required this.isSmall});

  final bool isSmall;

  @override
  State<WriteButton> createState() => _WriteButtonState();
}

class _WriteButtonState extends State<WriteButton> {
  bool _isOpen = false;

  Future<void> _open() async {
    AppHaptics.select();
    final box = context.findRenderObject()! as RenderBox;
    final bottom = MediaQuery.sizeOf(context).height - box.localToGlobal(box.size.bottomRight(Offset.zero)).dy;
    setState(() => _isOpen = true);
    final type = await showGeneralDialog<MarketType>(
      context: context,
      barrierDismissible: true,
      barrierLabel: '닫기',
      barrierColor: const Color(0x73000000),
      transitionDuration: AppMotion.of(context, AppMotion.fast),
      transitionBuilder: (_, _, _, child) => child,
      pageBuilder: (_, animation, _) => _Menu(animation: animation, bottom: bottom),
    );
    if (!mounted) return;
    setState(() => _isOpen = false);
    if (type != null) context.push('/market/write?type=${type.code}');
  }

  @override
  Widget build(BuildContext context) {
    // 글자를 키우면 단추도 함께 커진다
    final grown = max(0.0, MediaQuery.textScalerOf(context).scale(16) - 16);
    final size = widget.isSmall
        ? const Size.square(MarketSize.writeSmall)
        : Size(MarketSize.write.width + grown * 3, MarketSize.write.height + grown);
    final duration = AppMotion.of(context, AppMotion.fast);
    return Visibility.maintain(
      visible: !_isOpen,
      child: Semantics(
        button: true,
        label: '글쓰기',
        excludeSemantics: true,
        onTap: _open,
        child: PressScale(
          child: GestureDetector(
            onTap: _open,
            child: AnimatedContainer(
              duration: duration,
              curve: AppMotion.enter,
              width: size.width,
              height: size.height,
              clipBehavior: Clip.antiAlias,
              decoration: ShapeDecoration(
                color: context.colors.fgBrand,
                shape: const StadiumBorder(),
                shadows: [BoxShadow(color: context.colors.shadow, blurRadius: 14, offset: const Offset(0, 4))],
              ),
              // 줄어드는 동안 글자가 넘치지 않고 잘린다
              child: OverflowBox(
                minWidth: 0,
                maxWidth: double.infinity,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedScale(
                      scale: widget.isSmall ? 1.3 : 1,
                      duration: duration,
                      child: const LineIcon(_plusPath, size: 20, color: AppColors.onSolid),
                    ),
                    AnimatedSize(
                      duration: duration,
                      curve: AppMotion.enter,
                      child: widget.isSmall
                          ? const SizedBox.shrink()
                          : Padding(
                              padding: const EdgeInsets.only(left: AppSpace.s4),
                              child: Text('글쓰기', maxLines: 1, style: MarketText.write),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Menu extends StatelessWidget {
  const _Menu({required this.animation, required this.bottom});

  final Animation<double> animation;

  /// 단추가 있던 자리. 화면 아래에서 잰다.
  final double bottom;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final move = CurvedAnimation(parent: animation, curve: AppMotion.enter, reverseCurve: AppMotion.enter.flipped);
    return Padding(
      padding: EdgeInsets.fromLTRB(MarketSize.writeSide, 0, MarketSize.writeSide, bottom),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: MarketSize.menuGap,
        children: [
          AnimatedBuilder(
            animation: move,
            builder: (_, child) =>
                Transform.translate(offset: Offset(0, MarketSize.menuRise * (1 - move.value)), child: child),
            child: FadeTransition(
              opacity: move,
              child: Semantics(
                role: SemanticsRole.menu,
                explicitChildNodes: true,
                child: Material(
                  color: colors.bgFloating,
                  elevation: 4,
                  shadowColor: colors.shadow,
                  borderRadius: BorderRadius.circular(AppRadius.r3),
                  clipBehavior: Clip.antiAlias,
                  child: SizedBox(
                    width: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.6).scale(MarketSize.menuWidth),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
                      child: Column(children: [for (final type in MarketType.values) _row(context, type)]),
                    ),
                  ),
                ),
              ),
            ),
          ),
          FadeTransition(
            opacity: move,
            child: Material(
              color: colors.bgFloating,
              shape: const CircleBorder(),
              child: SizedBox.square(
                dimension: MarketSize.writeSmall,
                child: IconButton(
                  tooltip: '닫기',
                  onPressed: () => Navigator.pop(context),
                  icon: RotationTransition(
                    turns: move.drive(Tween(begin: 0, end: 1 / 8)),
                    child: const LineIcon(_plusPath, size: 26),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, MarketType type) => Semantics(
    role: SemanticsRole.menuItem,
    button: true,
    child: InkWell(
      onTap: () {
        AppHaptics.select();
        Navigator.pop(context, type);
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: MarketSize.touch),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
          child: Row(
            spacing: AppSpace.s10,
            children: [
              LineIcon(type.icon, size: 20, color: context.colors.fgBrand),
              Expanded(child: Text(type.label, style: MarketText.menu)),
            ],
          ),
        ),
      ),
    ),
  );
}
