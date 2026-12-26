import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/press_scale.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../feed/domain/entities/feed_post.dart';
import '../../../feed/presentation/feed_labels.dart';
import '../../../feed/presentation/providers/feed_data_providers.dart';
import '../../../feed/presentation/widgets/author_face.dart';
import '../../../feed/presentation/widgets/feed_photo.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../community_tab.dart';
import 'home_part.dart';

const _width = 132.0;
const _maxPhotos = 8;

/// 첫 화면의 새 사진. 피드와 같은 것을 받고, 올라온 것이 없으면 구역째 비운다.
class HomePhotos extends ConsumerWidget {
  const HomePhotos({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(feedListProvider(feedQuery));
    final all = ref.watch(feedPostsProvider);
    final posts = [for (final id in list.value?.ids ?? const <String>[]) ?all[id]];
    if (list.hasValue && !list.isReloading && posts.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HomePartTitle(title: '새 사진', onTap: () => context.go(CommunityTab.feed.path)),
        HomePart(
          value: list,
          onRetry: () => ref.invalidate(feedListProvider(feedQuery)),
          errorText: '사진을 불러오지 못했어요',
          loading: const Row(
            spacing: AppSpace.s8,
            children: [
              Skeleton(width: _width, height: _width * 5 / 4, radius: AppRadius.r3),
              Expanded(
                child: Skeleton(height: _width * 5 / 4, radius: AppRadius.r3),
              ),
            ],
          ),
          builder: (_) =>
              HomeRail(spacing: AppSpace.s8, children: [for (final post in posts.take(_maxPhotos)) _Photo(post)]),
        ),
        const SectionGap(),
        const SizedBox(height: AppSpace.s12),
      ],
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo(this.post);

  final FeedPost post;

  @override
  Widget build(BuildContext context) {
    void open() => context.push('/community/feed/${post.id}');
    return Semantics(
      button: true,
      label: '${authorLabel(post.author)}의 사진',
      excludeSemantics: true,
      onTap: open,
      child: PressScale(
        child: GestureDetector(
          onTap: open,
          child: SizedBox(
            width: _width,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s6,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.r3),
                  child: AspectRatio(
                    aspectRatio: FeedRatio.portrait.value,
                    child: FeedPhoto(post.photos.first, label: '', small: true),
                  ),
                ),
                AuthorName(
                  post.author,
                  style: Theme.of(context).textTheme.labelSmall
                      ?.copyWith(fontSize: AppFont.s14, fontWeight: AppFont.semibold),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
