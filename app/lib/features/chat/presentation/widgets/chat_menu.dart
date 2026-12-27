import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../chat_sizes.dart';

// Flutter의 메뉴가 위아래에 두는 여백
const _menuInset = 16.0;

/// 길게 누른 줄([near])의 바로 아래에 뜨는 작은 메뉴. 아래에 자리가 없으면 위에 뜬다. [atEnd]면 오른쪽에 맞춘다.
/// 고른 값을 돌려주고, 바깥을 누르면 null이다.
Future<T?> showChatMenu<T>(BuildContext context, Rect near, List<(T, String)> choices, {bool atEnd = false}) {
  AppHaptics.select();
  final screen = MediaQuery.sizeOf(context);
  final height = choices.length * ChatSize.menuRow + _menuInset;
  final below = near.bottom + ChatSize.menuGap;
  final fits = below + height < screen.height - MediaQuery.viewPaddingOf(context).bottom;
  final left = atEnd ? screen.width - ChatSize.side - ChatSize.menuWidth : ChatSize.menuLeft;
  return showMenu<T>(
    context: context,
    useRootNavigator: true,
    position: RelativeRect.fromLTRB(
      left,
      fits ? below : max(0, near.top - ChatSize.menuGap - height),
      screen.width - left - ChatSize.menuWidth,
      0,
    ),
    color: context.colors.bgFloating,
    surfaceTintColor: Colors.transparent,
    shadowColor: context.colors.shadow,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(ChatSize.menuRadius),
      side: BorderSide(color: context.colors.strokeWeak),
    ),
    constraints: const BoxConstraints.tightFor(width: ChatSize.menuWidth),
    popUpAnimationStyle: AnimationStyle(duration: AppMotion.of(context, AppMotion.fast)),
    items: [
      for (final (value, label) in choices)
        PopupMenuItem(
          value: value,
          height: ChatSize.menuRow,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontSize: ChatSize.menuFont, color: context.colors.fgNeutral),
          ),
        ),
    ],
  );
}

/// 길게 누르면 [child]가 놓인 자리를 준다.
class HoldSpot extends StatelessWidget {
  const HoldSpot({super.key, required this.onHold, required this.child});

  final ValueChanged<Rect> onHold;
  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onLongPress: () {
      final box = context.findRenderObject()! as RenderBox;
      onHold(box.localToGlobal(Offset.zero) & box.size);
    },
    child: child,
  );
}
