import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../community_providers.dart';
import '../../domain/entities/moderation.dart';
import '../community_labels.dart';

/// 좋아요. 누르면 바로 바뀌고 요청이 실패하면 되돌린다. 내가 쓴 것([mine])에는 누를 수 없고 수만 보인다.
/// [small]은 댓글에 다는 작은 버튼이다.
class LikeButton extends ConsumerStatefulWidget {
  /// 목록을 다시 받아 값이 바뀌면 화면에서 바꿔 둔 것을 버리게 받은 값을 key로 쓴다.
  LikeButton({required this.target, required this.mine, required this.liked, required this.count, this.small = false})
    : super(key: ValueKey((target, liked, count)));

  final CommunityTarget target;
  final bool mine;
  final bool liked;
  final int count;
  final bool small;

  @override
  ConsumerState<LikeButton> createState() => _LikeButtonState();
}

class _LikeButtonState extends ConsumerState<LikeButton> {
  late bool _on = widget.liked;
  bool _busy = false;

  Future<void> _toggle() async {
    if (_busy) return;
    _busy = true;
    AppHaptics.light();
    final next = !_on;
    setState(() => _on = next);
    final repository = ref.read(communityRepositoryProvider);
    final done = await attempt(context, () => repository.setLike(widget.target, liked: next));
    _busy = false;
    if (!done && mounted) setState(() => _on = !next);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final small = widget.small;
    final total = widget.count + (_on ? 1 : 0) - (widget.liked ? 1 : 0);
    final color = _on ? colors.fgBrand : (small ? colors.fgSubtle : colors.fgNeutral);
    return Semantics(
      toggled: _on,
      child: TextButton.icon(
        onPressed: widget.mine ? null : _toggle,
        style: TextButton.styleFrom(
          foregroundColor: color,
          disabledForegroundColor: color,
          backgroundColor: small ? null : colors.bgNeutralWeak,
          minimumSize: const Size(0, 46),
          padding: EdgeInsets.symmetric(horizontal: small ? AppSpace.s8 : AppSpace.s20),
          shape: const StadiumBorder(),
          textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: small ? AppFont.s14 : AppFont.s16),
        ),
        icon: LineIcon(heartPath, size: small ? 17 : 22, color: color, filled: _on),
        label: Text(total == 0 ? '좋아요' : '좋아요 $total'),
      ),
    );
  }
}
