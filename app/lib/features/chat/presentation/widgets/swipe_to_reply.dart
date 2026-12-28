import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/widgets/line_icon.dart';
import '../chat_icons.dart';
import '../chat_sizes.dart';

/// 이만큼 밀고 놓으면 답장한다.
const _enough = 56.0;

/// 메시지를 왼쪽으로 밀어 답장한다. 누구의 말이든 같은 쪽이라, 오른쪽으로 미는 뒤로 가기와 겹치지 않는다.
class SwipeToReply extends StatefulWidget {
  const SwipeToReply({super.key, required this.onReply, required this.child});

  /// 더 보낼 수 없는 방이면 null이고 밀리지 않는다.
  final VoidCallback? onReply;
  final Widget child;

  @override
  State<SwipeToReply> createState() => _SwipeToReplyState();
}

class _SwipeToReplyState extends State<SwipeToReply> {
  double _moved = 0;

  /// 한 번 미는 동안 진동은 한 번만 낸다.
  bool _felt = false;

  void _onUpdate(DragUpdateDetails details) {
    setState(() => _moved = (_moved - details.primaryDelta!).clamp(0, ChatSize.replyMost));
    if (_moved < _enough || _felt) return;
    _felt = true;
    AppHaptics.light();
  }

  void _release() => setState(() => _moved = 0);

  void _onEnd(DragEndDetails _) {
    final replies = _moved >= _enough;
    _release();
    if (replies) widget.onReply?.call();
  }

  @override
  Widget build(BuildContext context) {
    final canReply = widget.onReply != null;
    return GestureDetector(
      behavior: HitTestBehavior.translucent, // 짧은 말의 옆 빈자리를 밀어도 된다
      excludeFromSemantics: true,
      onHorizontalDragStart: canReply ? (_) => _felt = false : null,
      onHorizontalDragUpdate: canReply ? _onUpdate : null,
      onHorizontalDragEnd: canReply ? _onEnd : null,
      onHorizontalDragCancel: canReply ? _release : null,
      child: Stack(
        children: [
          if (_moved > 0)
            Positioned.fill(
              right: ChatSize.replySide,
              child: Align(
                alignment: Alignment.centerRight,
                child: Opacity(
                  opacity: max(0, _moved * 2 / _enough - 1).clamp(0, 1).toDouble(),
                  child: Container(
                    width: ChatSize.replyCircle,
                    height: ChatSize.replyCircle,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: context.colors.bgNeutralWeak, shape: BoxShape.circle),
                    child: LineIcon(replyPath, size: 18, color: context.colors.fgMuted),
                  ),
                ),
              ),
            ),
          AnimatedContainer(
            duration: _moved == 0 ? AppMotion.of(context, AppMotion.fast) : Duration.zero,
            curve: AppMotion.enter,
            transform: Matrix4.translationValues(-_moved, 0, 0),
            child: widget.child,
          ),
        ],
      ),
    );
  }
}
