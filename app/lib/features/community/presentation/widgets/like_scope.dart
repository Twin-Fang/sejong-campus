import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_haptics.dart';
import '../../community_providers.dart';
import '../../domain/entities/moderation.dart';
import '../community_labels.dart';

/// 지금 보일 좋아요. [toggle]이 null이면 내가 쓴 것이라 누를 수 없다.
typedef Likes = ({bool on, int total, VoidCallback? toggle});

String likeLabel(int total) => total == 0 ? '좋아요' : '좋아요 $total';

/// 좋아요를 누르면 바로 바꾸고 요청이 실패하면 되돌린다. 단추와 수가 떨어져 있는 댓글도 있어 모양은 [builder]가 그린다.
class LikeScope extends ConsumerStatefulWidget {
  /// 목록을 다시 받아 값이 바뀌면 화면에서 바꿔 둔 것을 버리게 받은 값을 key로 쓴다.
  LikeScope({required this.target, required this.mine, required this.liked, required this.count, required this.builder})
    : super(key: ValueKey((target, liked, count)));

  final CommunityTarget target;
  final bool mine;
  final bool liked;
  final int count;
  final Widget Function(BuildContext context, Likes likes) builder;

  @override
  ConsumerState<LikeScope> createState() => _LikeScopeState();
}

class _LikeScopeState extends ConsumerState<LikeScope> {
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
  Widget build(BuildContext context) => widget.builder(context, (
    on: _on,
    total: widget.count + (_on ? 1 : 0) - (widget.liked ? 1 : 0),
    toggle: widget.mine ? null : _toggle,
  ));
}
