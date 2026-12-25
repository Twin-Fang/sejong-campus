import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../me/presentation/widgets/detail_layout.dart';
import '../../../me/presentation/widgets/related.dart';
import '../providers/community_data_providers.dart';
import 'home_part.dart';
import 'post_row.dart';

/// 글 끝에서 같은 공간의 인기 글로 이어 준다. 방금 올린 글이면 같은 주제의 다른 글로 이어 준다.
class NextPosts extends ConsumerWidget {
  const NextPosts(this.after, {super.key});

  final AfterPost after;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final next = currentOf(ref.watch(nextPostsProvider(after)));
    if (next == null || next.posts.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: homeSide,
      child: Related(
        title: next.title,
        top: 0,
        children: [for (final post in next.posts) PostBrief(post: post)],
      ),
    );
  }
}
