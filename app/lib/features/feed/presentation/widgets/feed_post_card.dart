import 'dart:async';
import 'dart:math';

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
import '../../../official/presentation/providers/official_data_providers.dart';
import '../../../official/presentation/widgets/uploaded_by.dart';
import '../../domain/entities/feed_post.dart';
import '../../domain/repositories/feed_repository.dart';
import '../feed_labels.dart';
import '../feed_tone.dart';
import '../providers/feed_data_providers.dart';
import 'author_face.dart';
import 'comment_sheet.dart';
import 'feed_menu.dart';
import 'feed_photo.dart';
import 'pinch_zoom.dart';
import 'story_ring.dart';
import 'story_spot.dart';

/// 글과 아이콘의 양옆.
const _side = 12.0;

/// 장수 표시가 넘긴 뒤 머무는 시간.
const _countStay = Duration(seconds: 3);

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
  late final _heart = AnimationController(vsync: this, duration: AppMotion.loop);

  /// 사진을 넘긴 뒤 잠깐만 장수를 보인다.
  bool _isCounting = false;
  Timer? _countTimer;

  FeedPost get _post => widget.post;

  FeedPosts get _posts => ref.read(feedPostsProvider.notifier);

  @override
  void dispose() {
    _countTimer?.cancel();
    _heart.dispose();
    super.dispose();
  }

  void _like(bool liked) {
    AppHaptics.light();
    attempt(context, () => _posts.setLiked(_post.id, liked: liked));
  }

  // 두 번 눌러서는 좋아요를 풀지 않는다
  void _onDoubleTap() {
    if (AppMotion.of(context, AppMotion.loop) != Duration.zero) _heart.forward(from: 0);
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

  void _onPage(int page) {
    _countTimer?.cancel();
    _countTimer = Timer(_countStay, () => setState(() => _isCounting = false));
    setState(() {
      _page = page;
      _isCounting = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final post = _post;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _head(post),
        _photos(post),
        if (post.photos.length > 1) _Dots(count: post.photos.length, at: _page),
        _actions(post),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: _side),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (post.content.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3.5),
                  child: _Caption(post: post, folded: widget.folded),
                ),
              Text(ago(post.createdAt), style: FeedText.s12),
              UploadedBy(post.uploader),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.s4),
      ],
    );
  }

  Widget _head(FeedPost post) {
    final author = post.author;
    final group = ref
        .watch(storiesProvider)
        .value
        ?.where((group) => group.author.id == author.id && group.stories.isNotEmpty)
        .firstOrNull;
    void openProfile() => context.push(authorPath(author));
    return Padding(
      padding: const EdgeInsets.only(left: 7, top: 17, bottom: 3),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: group == null ? '${authorLabel(author)}의 프로필' : '${authorLabel(author)}의 스토리',
            excludeSemantics: true,
            onTap: group == null ? openProfile : () => context.push('/community/stories/${author.id}'),
            child: GestureDetector(
              onTap: group == null ? openProfile : () => context.push('/community/stories/${author.id}'),
              child: StorySpot(
                id: author.id,
                child: StoryRing(author.avatar, face: 32, stroke: 2, gap: 2.5, seen: group?.seen, logo: logoOf(author)),
              ),
            ),
          ),
          const SizedBox(width: 3.5),
          Expanded(
            child: MergeSemantics(
              child: Semantics(
                link: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: openProfile,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AuthorName(author, style: FeedText.s14.strong),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(ago(post.createdAt), style: FeedText.s12.tint(FeedTone.ink)),
                          if (post.audience == FeedAudience.friends) ...[
                            Text(' · ', style: FeedText.s12.tint(FeedTone.ink)),
                            const FriendsOnly(color: FeedTone.ink),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: '사진 더 보기',
            onPressed: _openMenu,
            style: IconButton.styleFrom(
              fixedSize: const Size(44, 44),
              padding: EdgeInsets.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            icon: const LineIcon(FeedGlyph.more, color: FeedTone.ink),
          ),
        ],
      ),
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
            onPageChanged: _onPage,
            itemBuilder: (_, index) => PinchZoom(
              child: FeedPhoto(
                post.photos[index],
                label: '${authorLabel(post.author)}의 사진 ${post.photos.length}장 가운데 ${index + 1}번째',
              ),
            ),
          ),
          if (post.photos.length > 1)
            Positioned(
              top: AppSpace.s14,
              right: AppSpace.s14,
              child: ExcludeSemantics(
                child: AnimatedOpacity(
                  opacity: _isCounting ? 1 : 0,
                  duration: AppMotion.of(context, AppMotion.fast),
                  child: Container(
                    height: 26,
                    constraints: const BoxConstraints(minWidth: 38),
                    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s10),
                    alignment: Alignment.center,
                    decoration: ShapeDecoration(
                      color: FeedTone.ink.withValues(alpha: .7),
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      '${_page + 1}/${post.photos.length}',
                      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4),
                      style: FeedText.s12.tint(AppColors.onSolid),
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
                    opacity: _heartOpacity.transform(at),
                    child: Transform.scale(scale: _heartScale.transform(at), child: child),
                  );
                },
                // 밝은 사진에서도 보이게 조금 큰 어두운 하트를 뒤에 둔다
                child: const Stack(
                  alignment: Alignment.center,
                  children: [
                    LineIcon(FeedGlyph.heart, size: 102, color: Color(0x33000000), filled: true, strokeWidth: 1),
                    LineIcon(FeedGlyph.heart, size: 96, color: AppColors.onSolid, filled: true, strokeWidth: 1),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _actions(FeedPost post) => Padding(
    padding: EdgeInsets.only(top: post.photos.length > 1 ? 1.5 : 3, bottom: 1.5),
    child: Row(
      children: [
        _Action(
          label: '좋아요 ${post.likeCount}',
          path: FeedGlyph.heart,
          size: 27,
          count: post.likeCount,
          toggled: post.liked,
          color: post.liked ? FeedTone.like : FeedTone.ink,
          left: 10,
          onTap: () => _like(!post.liked),
        ),
        _Action(
          label: '댓글 ${post.commentCount}개 보기',
          path: FeedGlyph.comment,
          size: 27,
          count: post.commentCount,
          onTap: () => showCommentSheet(context, post.id),
        ),
        // 글 보내기(#1137)는 여기에 단추 하나로 더한다
        const Spacer(),
        _Action(
          label: post.saved ? '저장했어요. 누르면 저장을 풀어요' : '저장하기',
          path: FeedGlyph.bookmark,
          size: 26,
          toggled: post.saved,
          left: 7.5,
          onTap: _save,
        ),
      ],
    ),
  );
}

// 두 번 눌러 좋아요: 튀어 나와 머물다 작아지며 사라진다
final _heartScale = TweenSequence([
  TweenSequenceItem(tween: Tween(begin: .0, end: 1.2), weight: 15),
  TweenSequenceItem(tween: Tween(begin: 1.2, end: .95), weight: 15),
  TweenSequenceItem(tween: Tween(begin: .95, end: 1.0), weight: 15),
  TweenSequenceItem(tween: ConstantTween(1.0), weight: 35),
  TweenSequenceItem(tween: Tween(begin: 1.0, end: .0), weight: 20),
]);
final _heartOpacity = TweenSequence([
  TweenSequenceItem(tween: Tween(begin: .0, end: .9), weight: 15),
  TweenSequenceItem(tween: ConstantTween(.9), weight: 65),
  TweenSequenceItem(tween: Tween(begin: .9, end: .0), weight: 20),
]);

/// 사진 아래의 아이콘 단추와 그 옆의 수. 켜지면 아이콘이 살짝 커졌다 돌아온다.
class _Action extends StatelessWidget {
  const _Action({
    required this.label,
    required this.path,
    required this.size,
    required this.onTap,
    this.count = 0,
    this.toggled,
    this.color = FeedTone.ink,
    this.left = 5,
  });

  final String label;
  final String path;
  final double size;
  final VoidCallback onTap;
  final int count;
  final bool? toggled;
  final Color color;
  final double left;

  static final _pop = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.2), weight: 25),
    TweenSequenceItem(tween: Tween(begin: 1.2, end: .95), weight: 25),
    TweenSequenceItem(tween: Tween(begin: .95, end: 1.0), weight: 50),
  ]);

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    toggled: toggled,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        padding: EdgeInsets.only(left: left, right: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 3.5,
          children: [
            TweenAnimationBuilder(
              key: ValueKey(toggled),
              tween: Tween(begin: 0.0, end: 1.0),
              duration: toggled ?? false ? AppMotion.of(context, AppMotion.select) : Duration.zero,
              builder: (_, at, child) => Transform.scale(scale: _pop.transform(at), child: child),
              child: LineIcon(path, size: size, color: color, filled: toggled ?? false),
            ),
            if (count > 0) Text('$count', style: FeedText.s14.strong),
          ],
        ),
      ),
    ),
  );
}

/// 여러 장 가운데 몇 번째인지. 다섯 장이 넘으면 지금 사진 둘레만 보이고 끝으로 갈수록 작아진다.
class _Dots extends StatefulWidget {
  const _Dots({required this.count, required this.at});

  final int count;
  final int at;

  @override
  State<_Dots> createState() => _DotsState();
}

class _DotsState extends State<_Dots> {
  static const _pitch = 10.5;

  /// 다섯 장까지는 모두, 넘으면 셋을 온전한 크기로 보인다.
  late final _full = widget.count > 5 ? 3 : 5;

  /// 온전한 크기로 보이는 첫 점.
  int _first = 0;

  @override
  void didUpdateWidget(_Dots oldWidget) {
    super.didUpdateWidget(oldWidget);
    _first = _first.clamp(max(0, widget.at - _full + 1), widget.at);
  }

  double _sizeOf(int index) => switch (max(_first - index, index - (_first + _full - 1))) {
    <= 0 => index == widget.at ? 7.5 : 7,
    1 => 5,
    2 => 2.5,
    _ => 0,
  };

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Padding(
      padding: const EdgeInsets.only(top: 11.5),
      child: SizedBox(
        height: 8,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var index = 0; index < widget.count; index++)
              AnimatedContainer(
                duration: AppMotion.of(context, AppMotion.normal),
                curve: Curves.easeOut,
                width: _sizeOf(index) == 0 ? 0 : _pitch,
                height: _sizeOf(index),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: index == widget.at ? FeedTone.go : FeedTone.line,
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

/// "이름 본문". 접혔으면 한 줄과 "더 보기"만 보이고 누르면 다 펼친다.
class _Caption extends StatefulWidget {
  const _Caption({required this.post, required this.folded});

  final FeedPost post;
  final bool folded;

  @override
  State<_Caption> createState() => _CaptionState();
}

class _CaptionState extends State<_Caption> {
  static const _more = '더 보기';

  late bool _folded = widget.folded;

  TextSpan _span(String content, {bool isCut = false}) => TextSpan(
    style: FeedText.s14,
    children: [
      TextSpan(
        text: widget.post.author.name,
        style: const TextStyle(fontWeight: AppFont.semibold),
      ),
      TextSpan(text: ' $content'),
      if (isCut) ...const [
        TextSpan(text: '... '),
        TextSpan(
          text: _more,
          style: TextStyle(color: FeedTone.sub),
        ),
      ],
    ],
  );

  /// 한 줄에 들어가게 자른 글. 다 들어가면 null이다.
  String? _cut(BuildContext context, double width) {
    final content = widget.post.content, firstLine = content.split('\n').first;
    final painter = TextPainter(
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    );
    bool fits(TextSpan span) {
      painter
        ..text = span
        ..layout(maxWidth: width);
      return !painter.didExceedMaxLines;
    }

    try {
      if (firstLine == content && fits(_span(content))) return null;
      final letters = firstLine.characters;
      var low = 0, high = letters.length;
      while (low < high) {
        final middle = (low + high + 1) ~/ 2;
        fits(_span(letters.take(middle).string, isCut: true)) ? low = middle : high = middle - 1;
      }
      // 문장 끝에서 잘리면 마침표가 이어져 보인다
      return letters.take(low).string.trimRight().replaceFirst(RegExp(r'\.+$'), '');
    } finally {
      painter.dispose();
    }
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final cut = _folded ? _cut(context, box.maxWidth) : null;
      if (cut == null) return Text.rich(_span(keepWords(widget.post.content)));
      void unfold() => setState(() => _folded = false);
      return Semantics(
        button: true,
        label: '${widget.post.author.name} ${widget.post.content}',
        onTapHint: _more,
        excludeSemantics: true,
        onTap: unfold,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: unfold,
          child: Text.rich(_span(cut, isCut: true), maxLines: 1, overflow: TextOverflow.clip),
        ),
      );
    },
  );
}
