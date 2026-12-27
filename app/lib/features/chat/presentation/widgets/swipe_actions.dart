import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../chat_sizes.dart';

typedef SwipeAction = ({String label, String icon, Color color, Color ink, VoidCallback onTap});

/// 왼쪽으로 밀면 오른쪽에서 단추가 나오는 줄. 목록에서 한 줄만 열려 있게 [open]에 열린 줄의 [id]를 둔다.
class SwipeActions extends StatefulWidget {
  const SwipeActions({super.key, required this.id, required this.open, required this.actions, required this.child});

  final String id;
  final ValueNotifier<String?> open;
  final List<SwipeAction> actions;
  final Widget child;

  @override
  State<SwipeActions> createState() => _SwipeActionsState();
}

class _SwipeActionsState extends State<SwipeActions> {
  double _moved = 0;
  bool _isDragging = false;

  double get _most => widget.actions.length * ChatSize.swipeAction;

  @override
  void initState() {
    super.initState();
    widget.open.addListener(_follow);
  }

  @override
  void dispose() {
    widget.open.removeListener(_follow);
    super.dispose();
  }

  void _follow() {
    if (widget.open.value != widget.id && _moved != 0) setState(() => _moved = 0);
  }

  void _settle(bool opens) {
    setState(() {
      _isDragging = false;
      _moved = opens ? _most : 0;
    });
    if (opens) {
      widget.open.value = widget.id;
    } else if (widget.open.value == widget.id) {
      widget.open.value = null;
    }
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    excludeFromSemantics: true,
    onHorizontalDragStart: (_) => _isDragging = true,
    onHorizontalDragUpdate: (details) => setState(() => _moved = (_moved - details.primaryDelta!).clamp(0, _most)),
    onHorizontalDragEnd: (details) {
      final speed = details.primaryVelocity ?? 0;
      _settle(speed.abs() > 300 ? speed < 0 : _moved > _most / 2);
    },
    onHorizontalDragCancel: () => _settle(widget.open.value == widget.id),
    child: ClipRect(
      child: Stack(
        children: [
          if (_moved > 0)
            Positioned.fill(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [for (final action in widget.actions) _button(context, action)],
              ),
            ),
          AnimatedContainer(
            duration: _isDragging ? Duration.zero : AppMotion.of(context, AppMotion.fast),
            curve: AppMotion.enter,
            transform: Matrix4.translationValues(-_moved, 0, 0),
            color: context.colors.bgDefault,
            // 열려 있을 때 줄을 누르면 방을 열지 않고 닫는다
            child: GestureDetector(
              excludeFromSemantics: true,
              onTap: _moved > 0 ? () => _settle(false) : null,
              child: AbsorbPointer(absorbing: _moved > 0, child: widget.child),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _button(BuildContext context, SwipeAction action) => SizedBox(
    width: ChatSize.swipeAction,
    child: Material(
      color: action.color,
      child: InkWell(
        onTap: () {
          _settle(false);
          action.onTap();
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: AppSpace.s4,
          children: [
            LineIcon(action.icon, size: 20, color: action.ink),
            Text(
              action.label,
              maxLines: 1,
              textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2),
              style: Theme.of(context).textTheme.labelSmall?.copyWith(fontSize: ChatSize.listTag, color: action.ink),
            ),
          ],
        ),
      ),
    ),
  );
}
