import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/content_menu.dart';
import '../../../official/presentation/providers/official_data_providers.dart';
import '../../../official/presentation/widgets/uploaded_by.dart';
import '../../domain/entities/feed_post.dart';
import '../../domain/repositories/feed_repository.dart';
import '../feed_labels.dart';
import '../providers/feed_data_providers.dart';
import 'comment_sheet.dart';
import 'feed_menu.dart';
import 'feed_photo.dart';
import 'member_head.dart';

/// 이만큼 긴 글은 목록에서 줄여 보인다.
const _foldLines = 3;

/// 사진 글 하나: 올린 학생, 사진, 좋아요와 댓글과 저장, 글.
class FeedPostCard extends ConsumerStatefulWidget {
  const FeedPostCard({super.key, required this.post, required this.onGone, this.folded = true});

  final FeedPost post;

  /// 지우거나 차단해서 더 볼 수 없을 때 부른다.
  final VoidCallback onGone;

  /// 목록이면 긴 글을 접어 둔다.
  final bool folded;

  @override
  ConsumerState<FeedPostCard> createState() => _FeedPostCardState();
}

class _FeedPostCardState extends ConsumerState<FeedPostCard> with SingleTickerProviderStateMixin {
  int _page = 0;
  late bool _folded = widget.folded;
  late final _heart = AnimationController(vsync: this, duration: AppMotion.slow);

  FeedPost get _post => widget.post;

  FeedPosts get _posts => ref.read(feedPostsProvider.notifier);

  @override
  void dispose() {
    _heart.dispose();
    super.dispose();
  }

  void _like(bool liked) {
    AppHaptics.light();
    attempt(context, () => _posts.setLiked(_post.id, liked: liked));
  }

  // 두 번 눌러서는 좋아요를 풀지 않는다
  void _onDoubleTap() {
    if (AppMotion.of(context, AppMotion.slow) != Duration.zero) _heart.forward(from: 0);
    if (!_post.liked) _like(true);
  }

  void _save() {
    AppHaptics.light();
    attempt(context, () => _posts.setSaved(_post.id, saved: !_post.saved));
  }

  void _openMenu() => openFeedMenu(
    context,
    ref,
    target: (kind: FeedTargetKind.post, id: _post.id),
    mine: _post.mine,
    author: _post.author,
    onEdit: () => context.push('/community/feed/${_post.id}/edit'),
    onGone: () {
      _posts.removeWhere((post) => post.id == _post.id);
      if (_post.mine) {
        ref
          ..invalidate(feedProfileProvider)
          ..invalidate(officialProfileProvider);
      }
      widget.onGone();
    },
  );

  @override
  Widget build(BuildContext context) {
    final post = _post;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s6, AppSpace.s8, AppSpace.s4),
          child: Row(
            children: [
              Expanded(
                child: MemberHead(
                  member: post.author,
                  about: [?post.author.major, ago(post.createdAt)].join(' · '),
                  audience: post.audience,
                ),
              ),
              IconButton(
                tooltip: '사진 더 보기',
                onPressed: _openMenu,
                icon: LineIcon(morePath, size: 22, color: context.colors.fgSubtle),
              ),
            ],
          ),
        ),
        _photos(post),
        _actions(post),
        if (post.content.isNotEmpty) _content(post),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
          child: UploadedBy(post.uploader),
        ),
        const SizedBox(height: AppSpace.s20),
      ],
    );
  }

  Widget _photos(FeedPost post) => AspectRatio(
    aspectRatio: post.ratio.value,
    child: GestureDetector(
      onDoubleTap: _onDoubleTap,
      child: Stack(
        children: [
          PageView.builder(
            itemCount: post.photos.length,
            onPageChanged: (page) => setState(() => _page = page),
            itemBuilder: (_, index) => FeedPhoto(
              post.photos[index],
              label: '${authorLabel(post.author)}의 사진 ${post.photos.length}장 가운데 ${index + 1}번째',
            ),
          ),
          if (post.photos.length > 1)
            Positioned(
              top: AppSpace.s12,
              right: AppSpace.s12,
              child: ExcludeSemantics(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10, vertical: AppSpace.s4),
                  decoration: ShapeDecoration(
                    color: context.colors.fgNeutral.withValues(alpha: .65),
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    '${_page + 1}/${post.photos.length}',
                    style: const TextStyle(
                      fontSize: AppFont.s12,
                      fontWeight: AppFont.semibold,
                      color: AppColors.onSolid,
                    ),
                  ),
                ),
              ),
            ),
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _heart,
                builder: (_, child) {
                  final at = _heart.value;
                  if (at == 0 || at == 1) return const SizedBox();
                  return Opacity(
                    opacity: 1 - const Interval(.7, 1).transform(at),
                    child: Transform.scale(scale: AppMotion.bounce.transform((at / .5).clamp(0, 1)), child: child),
                  );
                },
                // 밝은 사진에서도 보이게 조금 큰 어두운 하트를 뒤에 둔다
                child: const Stack(
                  alignment: Alignment.center,
                  children: [
                    LineIcon(heartPath, size: 128, color: Color(0x40000000), filled: true, strokeWidth: 1),
                    LineIcon(heartPath, size: 120, color: AppColors.onSolid, filled: true, strokeWidth: 1),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _actions(FeedPost post) {
    final colors = context.colors;
    Widget action({
      required String label,
      required String path,
      required VoidCallback? onTap,
      int? count,
      bool? toggled,
      Color? color,
    }) => Semantics(
      button: true,
      toggled: toggled,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          foregroundColor: color ?? colors.fgNeutral,
          disabledForegroundColor: color ?? colors.fgNeutral,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8),
          textStyle: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: AppFont.s15),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpace.s6,
          children: [
            LineIcon(path, size: 26, color: color ?? colors.fgNeutral, filled: toggled ?? false),
            if (count != null && count > 0) Text('$count'),
          ],
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: AppSpace.s4),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Row(
            children: [
              action(
                label: '좋아요 ${post.likeCount}',
                path: heartPath,
                count: post.likeCount,
                toggled: post.liked,
                color: post.liked ? colors.fgBrand : null,
                onTap: () => _like(!post.liked),
              ),
              action(
                label: '댓글 ${post.commentCount}개 보기',
                path: chatPath,
                count: post.commentCount,
                onTap: () => showCommentSheet(context, post.id),
              ),
              const Spacer(),
              action(
                label: post.saved ? '저장했어요. 누르면 저장을 풀어요' : '저장하기',
                path: markPath,
                toggled: post.saved,
                onTap: _save,
              ),
            ],
          ),
          if (post.photos.length > 1)
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: AppSpace.s6,
              children: [
                for (var index = 0; index < post.photos.length; index++)
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: index == _page ? colors.fgBrand : colors.strokeWeak,
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _content(FeedPost post) {
    final style = Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: AppFont.regular);
    final text = keepWords(post.content);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
      child: LayoutBuilder(
        builder: (context, box) {
          var isLong = false;
          if (_folded) {
            final painter = TextPainter(
              text: TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(style)),
              textDirection: TextDirection.ltr,
              textScaler: MediaQuery.textScalerOf(context),
              maxLines: _foldLines,
            )..layout(maxWidth: box.maxWidth);
            isLong = painter.didExceedMaxLines;
            painter.dispose();
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                text,
                maxLines: isLong ? _foldLines : null,
                overflow: isLong ? TextOverflow.ellipsis : null,
                style: style,
              ),
              if (isLong)
                TextButton(
                  onPressed: () => setState(() => _folded = false),
                  style: TextButton.styleFrom(
                    foregroundColor: context.colors.fgSubtle,
                    minimumSize: const Size(44, 44),
                    padding: EdgeInsets.zero,
                    alignment: Alignment.centerLeft,
                  ),
                  child: const Text('글 더 보기'),
                ),
            ],
          );
        },
      ),
    );
  }
}
