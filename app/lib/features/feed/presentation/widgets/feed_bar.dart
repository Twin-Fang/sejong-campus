import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/widgets/tab_scroll.dart';
import '../../../community/presentation/community_tab.dart';

/// 피드의 머리줄 높이. 스토리 줄의 자리를 맞추느라 다른 탭보다 조금 낮다.
const feedBarHeight = 50.0;

final _scroll = tabScroll(CommunityTab.feed.path);

/// 내린 만큼 접히는 머리줄의 높이.
double get _folded => _scroll.hasClients ? min(max(_scroll.positions.last.pixels, 0), feedBarHeight) : 0;

/// 피드를 내리면 글과 함께 올라가며 흐려지는 머리줄. 시간이 보이는 맨 윗줄만 남는다.
class FeedBar extends StatelessWidget implements PreferredSizeWidget {
  const FeedBar({super.key, required this.child});

  final Widget child;

  @override
  Size get preferredSize => const Size.fromHeight(feedBarHeight);

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: Padding(
        padding: EdgeInsets.only(top: top),
        child: MediaQuery.removePadding(
          context: context,
          removeTop: true,
          child: ClipRect(
            child: AnimatedBuilder(
              animation: _scroll,
              builder: (_, child) => Align(
                alignment: Alignment.bottomCenter,
                heightFactor: 1 - _folded / feedBarHeight,
                child: Opacity(opacity: max(0, 1 - _folded / feedBarHeight * 1.4), child: child),
              ),
              child: SizedBox(height: feedBarHeight, child: child),
            ),
          ),
        ),
      ),
    );
  }
}

/// 머리줄이 접힌 만큼 목록의 앞을 채운다. 없으면 접히는 동안 글이 두 배로 빨리 올라간다.
class FeedBarSpace extends StatelessWidget {
  const FeedBarSpace({super.key});

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _scroll,
    builder: (_, _) => SizedBox(height: _folded),
  );
}
