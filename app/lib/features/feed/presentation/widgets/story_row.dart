import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/domain/entities/avatar.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../domain/entities/story.dart';
import '../feed_labels.dart';
import '../feed_tone.dart';
import '../providers/feed_data_providers.dart';
import '../providers/upload_provider.dart';
import '../start_upload.dart';
import 'author_face.dart';
import 'story_ring.dart';
import 'story_spot.dart';

const _face = 80.0;
const _ring = 93.0;
const _itemWidth = 105.0;

/// 옆으로 미는 스토리 줄. 내 것이 맨 앞이고, 올린 것이 없으면 눌러서 올린다.
class StoryRow extends ConsumerWidget {
  const StoryRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(storiesProvider);
    final groups = async.isReloading ? null : async.value;
    if (groups == null && async.hasError && !async.isLoading) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
        child: SectionFailed('스토리를 불러오지 못했어요', onRetry: () => ref.invalidate(storiesProvider)),
      );
    }
    final mine = groups?.where((group) => group.isMyOwn).firstOrNull;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.only(top: 3),
      physics: groups == null ? const NeverScrollableScrollPhysics() : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: groups == null
            ? [for (var index = 0; index < 6; index++) const _Waiting()]
            : [
                _Mine(mine),
                for (final group in groups)
                  if (!group.isMyOwn)
                    _Item(
                      label: '${authorLabel(group.author)}의 스토리${group.seen ? ', 모두 봤어요' : ''}',
                      name: group.author.name,
                      faded: group.seen,
                      onTap: () => context.push('/community/stories/${group.author.id}'),
                      child: StorySpot(
                        id: group.author.id,
                        child: StoryRing(
                          group.author.avatar,
                          face: _face,
                          seen: group.seen,
                          logo: logoOf(group.author),
                        ),
                      ),
                    ),
              ],
      ),
    );
  }
}

class _Mine extends ConsumerWidget {
  const _Mine(this.group);

  final StoryGroup? group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final group = this.group;
    final upload = ref.watch(uploadProvider(true));
    // 단체의 스토리는 내 줄이 아니라 아래의 줄(UploadBanner)로 보인다
    final isUploading = upload != null && upload.error == null && upload.draft.account == null;
    final avatar = ref.watch(meProvider).value?.avatar ?? Avatar.gate;
    return _Item(
      label: isUploading
          ? '내 스토리를 올리고 있어요'
          : group == null
          ? '내 스토리 올리기'
          : '내 스토리',
      name: '내 스토리',
      onTap: group == null
          ? () => startUpload(context, ref, story: true)
          : () => context.push('/community/stories/${group.author.id}'),
      child: StorySpot(
        id: group?.author.id ?? '',
        child: Stack(
          children: [
            TweenAnimationBuilder(
              tween: Tween(end: isUploading ? upload.progress : 0.0),
              duration: AppMotion.of(context, AppMotion.slow),
              builder: (_, progress, _) => StoryRing(
                avatar,
                face: _face,
                // 내 것은 새로 볼 것이 없어 회색 줄이다
                seen: group == null ? null : true,
                progress: isUploading ? progress : null,
              ),
            ),
            if (group == null && !isUploading)
              Positioned(
                right: 4,
                bottom: 4,
                // 흰 테두리까지 30, 원은 24
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: FeedTone.badge,
                    border: Border.all(color: context.colors.bgDefault, width: 3),
                  ),
                  child: const Center(child: LineIcon(plusPath, size: 16, color: AppColors.onSolid, strokeWidth: 3)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({required this.label, required this.name, required this.onTap, required this.child, this.faded = false});

  final String label;
  final String name;
  final bool faded;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: _itemWidth,
        child: Column(
          spacing: AppSpace.s2,
          children: [
            child,
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              // 칸이 좁아 더 키우면 이름이 잘린다
              textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
              style: faded ? FeedText.s12 : FeedText.s12.tint(FeedTone.ink),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Waiting extends StatelessWidget {
  const _Waiting();

  @override
  Widget build(BuildContext context) => const SizedBox(
    width: _itemWidth,
    child: Column(
      spacing: AppSpace.s4,
      children: [
        SizedBox.square(
          dimension: _ring,
          child: Center(
            child: Skeleton(width: _face, height: _face, radius: _face / 2),
          ),
        ),
        Skeleton(width: 44, height: 12),
      ],
    ),
  );
}
