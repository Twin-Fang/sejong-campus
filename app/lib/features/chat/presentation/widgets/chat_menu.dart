import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../chat_sizes.dart';

/// 길게 누른 줄([near])의 바로 아래에 뜨는 작은 메뉴. 아래에 자리가 없으면 위에 뜬다. [atEnd]면 오른쪽에 맞춘다.
/// [choices]는 값, 이름, 그림이다. 고른 값을 돌려주고, 바깥을 누르면 null이다.
/// [panel]은 메뉴와 조금 떨어져 뜨는 한 줄짜리 판이다. [atEnd]면 메뉴 아래, 아니면 위에 둔다.
Future<T?> showChatMenu<T>(
  BuildContext context,
  Rect near,
  List<(T, String, String)> choices, {
  bool atEnd = false,
  Widget? panel,
}) async {
  if (choices.isEmpty && panel == null) return null;
  AppHaptics.select();
  final navigator = Navigator.of(context, rootNavigator: true);
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  final menu = choices.isEmpty ? null : _MenuCard(child: _Choices(choices));
  final card = panel == null ? null : _MenuCard(child: panel);
  return navigator.push(
    RawDialogRoute<T>(
      barrierColor: Colors.transparent,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      transitionDuration: AppMotion.of(context, AppMotion.fast),
      transitionBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
      pageBuilder: (context, _, _) => themes.wrap(
        CustomSingleChildLayout(
          delegate: _MenuSpot(near, atEnd: atEnd, safe: MediaQuery.viewPaddingOf(context)),
          child: SingleChildScrollView(
            clipBehavior: Clip.none,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: ChatSize.menuPanelGap,
              children: atEnd ? [?menu, ?card] : [?card, ?menu],
            ),
          ),
        ),
      ),
    ),
  );
}

/// 누른 줄의 아래, 자리가 없으면 위. 어느 쪽에도 없으면 화면 안에 들어오게 옮긴다.
class _MenuSpot extends SingleChildLayoutDelegate {
  const _MenuSpot(this.near, {required this.atEnd, required this.safe});

  final Rect near;
  final bool atEnd;
  final EdgeInsets safe;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(maxHeight: constraints.maxHeight - safe.vertical).tighten(width: ChatSize.menuWidth);

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final below = near.bottom + ChatSize.menuGap;
    final fits = below + childSize.height <= size.height - safe.bottom;
    return Offset(
      atEnd ? size.width - ChatSize.menuRight - childSize.width : ChatSize.menuLeft,
      fits ? below : max(safe.top, near.top - ChatSize.menuGap - childSize.height),
    );
  }

  @override
  bool shouldRelayout(_MenuSpot old) => near != old.near || atEnd != old.atEnd || safe != old.safe;
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.bgFloating,
    elevation: 8,
    shadowColor: context.colors.shadow,
    surfaceTintColor: Colors.transparent,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(ChatSize.menuRadius),
      side: BorderSide(color: context.colors.strokeWeak),
    ),
    child: child,
  );
}

class _Choices<T> extends StatelessWidget {
  const _Choices(this.choices);

  final List<(T, String, String)> choices;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final (index, (value, label, icon)) in choices.indexed) ...[
        if (index > 0) const Divider(height: 1),
        MergeSemantics(
          child: Semantics(
            button: true,
            child: InkWell(
              onTap: () => Navigator.pop(context, value),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: ChatSize.menuRow),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(fontSize: ChatSize.menuFont, color: context.colors.fgNeutral),
                        ),
                      ),
                      LineIcon(icon, size: 20),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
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
