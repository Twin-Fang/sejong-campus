import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/new_id.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../official/presentation/providers/official_data_providers.dart';
import '../../../official/presentation/widgets/uploaded_by.dart';
import '../../domain/entities/feed_post.dart';
import '../../domain/entities/story.dart';
import '../../domain/repositories/feed_repository.dart';
import '../../feed_providers.dart';
import '../feed_labels.dart';
import '../feed_tone.dart';
import '../providers/feed_data_providers.dart';
import '../story_style.dart';
import 'author_face.dart';
import 'feed_menu.dart';
import 'pop_icon.dart';
import 'send_sheet.dart';
import 'story_picture.dart';
import 'story_sticker_layer.dart';
import 'story_viewers.dart';

/// 사진 한 장이 머무는 시간.
const _stay = Duration(seconds: 5);

/// 이만큼 누르고 있으면 넘기지 않고 멈춘 것으로 보고 진행 줄과 단추를 숨긴다.
const _holdAfter = Duration(milliseconds: 200);
const _hide = Duration(milliseconds: 150);

/// 아래 줄(답장, 본 사람)의 높이와 사진과의 사이.
const _footer = 44.0;
const _footerGap = 8.5;

// 서버 StoryReplyRequest의 @Size와 맞춘다
const _maxReply = 900;

/// 멈추는 까닭. 하나라도 있으면 시간이 가지 않는다. reading은 화면 낭독기를 켰을 때다.
enum _Pause { hold, typing, sheet, background, covered, loading, reading }

/// 한 학생의 스토리들. [active]일 때만 시간이 간다.
class StoryStudent extends ConsumerStatefulWidget {
  const StoryStudent({
    super.key,
    required this.group,
    required this.storyId,
    required this.active,
    required this.raised,
    required this.onNext,
    required this.onPrevious,
    required this.onClose,
  });

  final StoryGroup group;

  /// 먼저 볼 스토리. 이 학생의 것이 아니거나 null이면 아직 안 본 것부터 본다.
  final String? storyId;
  final bool active;

  /// 화면을 위로 밀 때마다 바뀐다.
  final Listenable raised;

  /// 마지막 사진 다음과 첫 사진 앞. 앞 학생이 없으면 null이다.
  final VoidCallback onNext;
  final VoidCallback? onPrevious;
  final VoidCallback onClose;

  @override
  ConsumerState<StoryStudent> createState() => _StoryStudentState();
}

class _StoryStudentState extends ConsumerState<StoryStudent> with SingleTickerProviderStateMixin {
  // "동작 줄이기"를 켜도 5초는 그대로 머문다. 기본값이면 20배 빨라진다
  late final _time = AnimationController(vsync: this, duration: _stay, animationBehavior: AnimationBehavior.preserve)
    ..addStatusListener((status) {
      if (status.isCompleted) _next();
    });
  late final AppLifecycleListener _lifecycle;
  final _pauses = {_Pause.loading};
  final _reply = TextEditingController();
  final _focus = FocusNode();

  late int _index = _first;
  bool _isSending = false;

  /// 누르고 있어 진행 줄과 단추를 숨겼는지.
  bool _isHidden = false;
  Timer? _hideTimer;
  final _viewers = GlobalKey<StoryViewersButtonState>();

  /// 다시 보낼 때 같은 값을 써야 답장이 두 번 가지 않는다.
  String _replyId = newId();

  int get _first {
    final stories = widget.group.stories;
    final picked = stories.indexWhere((story) => story.id == widget.storyId);
    return picked >= 0 ? picked : max(0, stories.indexWhere((story) => !story.seen));
  }

  Story get _story => widget.group.stories[_index];

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onInactive: () => _pause(_Pause.background, true),
      onResume: () => _pause(_Pause.background, false),
    );
    _focus.addListener(() => _pause(_Pause.typing, _focus.hasFocus));
    widget.raised.addListener(_onRaised);
  }

  void _onRaised() {
    if (!widget.active) return;
    if (widget.group.mine) {
      _viewers.currentState?.open();
    } else if (widget.group.friend) {
      _focus.requestFocus();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 위에 다른 화면이 열리면 이 화면의 움직임이 꺼진다
    _set(_Pause.covered, !TickerMode.valuesOf(context).enabled);
    _set(_Pause.reading, MediaQuery.accessibleNavigationOf(context));
    _run();
  }

  @override
  void didUpdateWidget(StoryStudent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active == widget.active) return;
    if (!widget.active) _focus.unfocus();
    _run();
  }

  @override
  void dispose() {
    widget.raised.removeListener(_onRaised);
    _hideTimer?.cancel();
    _lifecycle.dispose();
    _time.dispose();
    _reply.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _set(_Pause reason, bool on) => on ? _pauses.add(reason) : _pauses.remove(reason);

  void _pause(_Pause reason, bool on) {
    if (!mounted) return;
    setState(() => _set(reason, on));
    _run();
  }

  void _run() {
    if (!widget.active || _pauses.isNotEmpty) return _time.stop();
    if (!_time.isAnimating && !_time.isCompleted) _time.forward();
  }

  /// 사진이 보이거나, 볼 수 없는 것을 알게 된 때.
  void _onLoaded() {
    if (!mounted || !_pauses.remove(_Pause.loading)) return;
    _run();
    _tellSeen();
  }

  /// 옆 학생의 사진은 미리 받기만 하고, 화면에 왔을 때 본 것으로 알린다.
  void _tellSeen() {
    if (!widget.active || _pauses.contains(_Pause.loading) || widget.group.mine || !_told.add(_story.id)) return;
    final id = _story.id, author = widget.group.author;
    final container = ProviderScope.containerOf(context, listen: false);
    // 프로필에서 열었으면 돌아갔을 때 캐릭터의 줄이 바뀌어 있어야 한다
    ref
        .read(feedRepositoryProvider)
        .viewStory(id)
        .then(
          (_) => container.invalidate(
            author.official == null ? feedProfileProvider(author.id) : officialProfileProvider(author.id),
          ),
        )
        .ignore();
    Future.microtask(() {
      if (mounted) ref.read(storiesProvider.notifier).see(id);
    });
  }

  final _told = <String>{};

  void _show(int index) {
    setState(() {
      _index = index;
      _pauses.add(_Pause.loading);
    });
    _time.reset();
  }

  void _next() => _index + 1 < widget.group.stories.length ? _show(_index + 1) : widget.onNext();

  void _previous() {
    if (_index > 0) return _show(_index - 1);
    if (widget.onPrevious case final previous?) return previous();
    _time.reset();
    _run();
  }

  void _onDown(PointerDownEvent event) {
    if (_focus.hasFocus) return;
    _pause(_Pause.hold, true);
    _pressedAt = event.position;
    _hideTimer = Timer(_holdAfter, () => setState(() => _isHidden = true));
  }

  // 옆이나 아래로 밀기 시작했으면 멈추기만 하고 숨기지 않는다
  void _onMove(PointerMoveEvent event) {
    if ((event.position - _pressedAt).distance > kTouchSlop) _hideTimer?.cancel();
  }

  void _onUp(PointerEvent _) {
    _hideTimer?.cancel();
    // 놓은 것이 넘기기로 이어지지 않게, 누름을 다 처리한 뒤에 되돌린다
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _isHidden = false;
      _pause(_Pause.hold, false);
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  Offset _pressedAt = Offset.zero;

  void _onTap(TapUpDetails details) {
    if (_isHidden) return;
    if (_focus.hasFocus) return _focus.unfocus();
    details.localPosition.dx < context.size!.width / 3 ? _previous() : _next();
  }

  Future<void> _withSheet(Future<void> Function() open) async {
    _pause(_Pause.sheet, true);
    await open();
    _pause(_Pause.sheet, false);
  }

  void _openMenu() => _withSheet(
    () => openFeedMenu(
      context,
      ref,
      target: (kind: FeedTargetKind.story, id: _story.id),
      mine: widget.group.mine,
      author: widget.group.author,
      onGone: () {
        ref
          ..invalidate(storiesProvider)
          ..invalidate(feedProfileProvider)
          ..invalidate(officialProfileProvider);
        widget.onClose();
      },
    ),
  );

  Future<void> _send(String text) async {
    if (_isSending) return;
    setState(() => _isSending = true);
    final router = GoRouter.of(context);
    String? room;
    final sent = await attempt(
      context,
      () async => room = await ref.read(feedRepositoryProvider).replyStory(_story.id, _replyId, text),
    );
    if (!mounted) return;
    setState(() => _isSending = false);
    if (!sent) return;
    AppHaptics.light();
    _replyId = newId();
    _reply.clear();
    _focus.unfocus();
    showNotice(context, '답장을 보냈어요', actionLabel: '채팅 보기', onAction: () => router.push('/chat/$room'));
  }

  @override
  Widget build(BuildContext context) {
    final group = widget.group, story = _story;
    // 다음 사진을 미리 받아 두면 넘길 때 기다리지 않는다
    if (_index + 1 < group.stories.length) ref.watch(feedPhotoProvider(group.stories[_index + 1].photo));
    final photo = ref.watch(feedPhotoProvider(story.photo));
    if (photo.hasValue || (photo.hasError && !photo.isLoading)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _onLoaded();
        _tellSeen();
      });
    }
    // 보는 동안의 차례([group])는 연 때의 것이라, 하트와 스티커의 답은 목록의 지금 값을 읽는다
    final live =
        ref.watch(
          storiesProvider.select(
            (stories) => stories.value?.expand((group) => group.stories).where((it) => it.id == story.id).firstOrNull,
          ),
        ) ??
        story;
    final liked = live.liked;
    final media = MediaQuery.of(context), top = media.viewPadding.top;
    final isTyping = _focus.hasFocus;
    // 9:16이 기준이고, 낮은 화면에서는 아래 줄이 늘 보이게 사진을 줄인다
    final below = max(media.viewPadding.bottom, AppSpace.s8) + _footer + _footerGap;
    final height = min(media.size.width * 16 / 9, media.size.height - top - below);
    Widget chrome(Widget child) => IgnorePointer(
      ignoring: _isHidden,
      child: AnimatedOpacity(opacity: _isHidden ? 0 : 1, duration: AppMotion.of(context, _hide), child: child),
    );
    return Scaffold(
      backgroundColor: FeedTone.night,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          Positioned(
            top: top,
            left: 0,
            right: 0,
            height: height,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.r2),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Semantics(
                    label:
                        '${authorLabel(group.author)}의 스토리 ${group.stories.length}장 가운데 ${_index + 1}번째. ${story.content}',
                    onTapHint: '다음 사진 보기',
                    onTap: _next,
                    customSemanticsActions: {const CustomSemanticsAction(label: '이전 사진 보기'): _previous},
                    child: Listener(
                      onPointerDown: _onDown,
                      onPointerMove: _onMove,
                      onPointerUp: _onUp,
                      onPointerCancel: _onUp,
                      child: GestureDetector(
                        excludeFromSemantics: true,
                        behavior: HitTestBehavior.opaque,
                        onTapUp: _onTap,
                        child: ColoredBox(color: Colors.black, child: _picture(photo, story)),
                      ),
                    ),
                  ),
                  chrome(const Stack(children: [StoryShade()])),
                  if (photo.hasValue && live.stickers.isNotEmpty)
                    StoryStickerLayer(
                      key: ValueKey('stickers ${story.id}'),
                      story: live,
                      author: group.author,
                      mine: group.mine,
                      onHold: (isHeld) => _pause(_Pause.hold, isHeld),
                      onSheet: _withSheet,
                      onResults: () => _viewers.currentState?.open(),
                    ),
                  if (story.content.isNotEmpty)
                    Positioned(
                      left: AppSpace.s20,
                      right: AppSpace.s20,
                      bottom: AppSpace.s24,
                      child: IgnorePointer(
                        child: ExcludeSemantics(
                          child: Text(
                            keepWords(story.content),
                            style: storyTextStyle,
                            textScaler: media.textScaler.clamp(maxScaleFactor: 1.6),
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    top: AppSpace.s8,
                    left: 0,
                    right: 0,
                    // 한 줄에 이름과 시간과 단추가 함께 있어 더 키우면 이름이 잘린다
                    child: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.4, child: chrome(_header(story))),
                  ),
                ],
              ),
            ),
          ),
          if (isTyping)
            Positioned.fill(
              child: GestureDetector(
                excludeFromSemantics: true,
                onTap: _focus.unfocus,
                child: ColoredBox(color: Colors.black.withValues(alpha: .6)),
              ),
            ),
          Positioned(
            // 앞에 막과 이모지가 끼어들어도 답장 칸이 새로 만들어지면 자판이 올라오지 않는다
            key: const ValueKey('footer'),
            left: 18.5,
            // 단추의 누르는 자리는 그림보다 넓어 더 오른쪽까지 간다
            right: isTyping ? 18.5 : 5.5,
            // 자판이 없으면 사진 바로 아래, 있으면 자판 바로 위다
            top: isTyping ? null : top + height + _footerGap,
            bottom: isTyping ? max(media.viewInsets.bottom, media.viewPadding.bottom) + AppSpace.s8 : null,
            child: chrome(
              group.mine
                  ? Row(
                      children: [
                        Expanded(
                          child: StoryViewersButton(
                            key: _viewers,
                            storyId: story.id,
                            stickers: live.stickers,
                            isOfficial: group.author.official != null,
                            onOpen: _withSheet,
                          ),
                        ),
                        _sendButton(),
                      ],
                    )
                  : group.friend
                  ? _replyRow(isTyping: isTyping, liked: liked)
                  : Row(mainAxisAlignment: MainAxisAlignment.end, children: [_likeButton(liked), _sendButton()]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _picture(AsyncValue<Uint8List> photo, Story story) {
    if (photo.value case final bytes?) return StoryPicture(bytes, key: ValueKey(story.id));
    if (!photo.hasError || photo.isLoading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.onSolid));
    }
    final isGone = switch (photo.error) {
      AppException(statusCode: 404) => true,
      _ => false,
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s32),
        child: Text(
          isGone ? '지금은 볼 수 없는 스토리예요' : '사진을 불러오지 못했어요',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(color: AppColors.onSolid),
        ),
      ),
    );
  }

  Widget _header(Story story) {
    final group = widget.group, author = group.author;
    final name = FeedText.s14.strong.tint(AppColors.onSolid), dim = AppColors.onSolid.withValues(alpha: .7);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s8),
          child: AnimatedBuilder(
            animation: _time,
            builder: (_, _) => Row(
              spacing: 3,
              children: [
                for (var index = 0; index < group.stories.length; index++)
                  Expanded(
                    child: LinearProgressIndicator(
                      value: index < _index
                          ? 1
                          : index == _index
                          ? _time.value
                          : 0,
                      minHeight: 3,
                      borderRadius: BorderRadius.circular(2),
                      color: AppColors.onSolid.withValues(alpha: .8),
                      backgroundColor: AppColors.onSolid.withValues(alpha: .3),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 1.5),
        Row(
          children: [
            Expanded(
              child: MergeSemantics(
                child: Semantics(
                  link: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => context.push(authorPath(author)),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(11.5, AppSpace.s6, 0, AppSpace.s6),
                      child: Row(
                        children: [
                          AuthorFace(author, size: 32),
                          const SizedBox(width: 12.5),
                          Flexible(
                            child: group.isMyOwn
                                ? Text('내 스토리', maxLines: 1, overflow: TextOverflow.ellipsis, style: name)
                                : AuthorName(author, style: name),
                          ),
                          const SizedBox(width: AppSpace.s8),
                          Text(ago(story.createdAt).replaceFirst(' 전', ''), style: FeedText.s14.tint(dim)),
                          if (story.audience == FeedAudience.friends) ...[
                            const SizedBox(width: AppSpace.s8),
                            const Flexible(child: FriendsOnly(color: AppColors.onSolid)),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            _headButton('스토리 더 보기', FeedGlyph.more, 22, _openMenu),
            _headButton('닫기', FeedGlyph.close, 24, widget.onClose),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12),
          child: UploadedBy(story.uploader, color: AppColors.onSolid),
        ),
      ],
    );
  }

  Widget _headButton(String label, String icon, double size, VoidCallback onTap) => IconButton(
    tooltip: label,
    onPressed: onTap,
    style: IconButton.styleFrom(
      fixedSize: const Size(40, 44),
      minimumSize: Size.zero,
      padding: EdgeInsets.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    icon: LineIcon(icon, size: size, color: AppColors.onSolid),
  );

  /// 답장 칸과 하트와 보내기. 답장을 적는 동안에는 칸이 단추의 자리까지 넓어진다.
  Widget _replyRow({required bool isTyping, required bool liked}) => ValueListenableBuilder(
    valueListenable: _reply,
    builder: (_, value, _) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isTyping && value.text.isEmpty) _QuickEmojis(onPick: _isSending ? null : _send),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: _replyField(value.text)),
            if (!isTyping) ...[const SizedBox(width: 11), _likeButton(liked), _sendButton()],
          ],
        ),
      ],
    ),
  );

  Widget _likeButton(bool liked) {
    final id = _story.id;
    return _footButton(
      '좋아요',
      PopIcon(
        FeedGlyph.heart,
        key: ValueKey(id),
        size: 26,
        color: liked ? FeedTone.like : AppColors.onSolid,
        on: liked,
      ),
      () {
        AppHaptics.light();
        attempt(context, () => ref.read(storiesProvider.notifier).setLiked(id, liked: !liked));
      },
      toggled: liked,
    );
  }

  Widget _sendButton() => _footButton(
    '보내기',
    const LineIcon(FeedGlyph.plane, size: 28, color: AppColors.onSolid),
    () => _withSheet(() => showStorySendSheet(context, widget.group.author, _story)),
  );

  Widget _footButton(String label, Widget icon, VoidCallback onTap, {bool? toggled}) => Semantics(
    button: true,
    toggled: toggled,
    label: label,
    onTap: onTap,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 40,
        height: _footer,
        child: Center(child: icon),
      ),
    ),
  );

  Widget _replyField(String text) {
    final style = FeedText.s14.tint(AppColors.onSolid);
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(_footer / 2)),
      borderSide: BorderSide(color: Color(0xFF484A4C)),
    );
    return Stack(
      alignment: Alignment.bottomRight,
      children: [
        TextField(
          controller: _reply,
          focusNode: _focus,
          minLines: 1,
          maxLines: 4,
          maxLength: _maxReply,
          style: style,
          cursorColor: AppColors.onSolid,
          decoration: InputDecoration(
            hintText: '답장을 적어 보세요',
            hintMaxLines: 1,
            hintStyle: style,
            counterText: '',
            isDense: true,
            filled: true,
            fillColor: FeedTone.night,
            contentPadding: EdgeInsets.fromLTRB(16, 13, text.trim().isEmpty ? 16 : 76, 13),
            enabledBorder: border,
            focusedBorder: border,
          ),
        ),
        if (text.trim().isNotEmpty)
          TextButton(
            onPressed: _isSending ? null : () => _send(text),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.onSolid,
              disabledForegroundColor: AppColors.onSolid.withValues(alpha: .5),
              minimumSize: const Size(64, _footer),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: FeedText.s14.strong,
            ),
            child: const Text('보내기'),
          ),
      ],
    );
  }
}

/// 답장 칸을 누르면 나오는 빠른 공감. 누르면 그 이모지를 바로 답장으로 보낸다.
class _QuickEmojis extends StatelessWidget {
  const _QuickEmojis({required this.onPick});

  static const _inRow = 4;

  final ValueChanged<String>? onPick;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpace.s40),
    child: Column(
      children: [
        Text('빠른 공감', style: FeedText.s14.strong.tint(AppColors.onSolid)),
        const SizedBox(height: AppSpace.s16),
        for (var from = 0; from < storyEmojis.length; from += _inRow)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final emoji in storyEmojis.skip(from).take(_inRow))
                Semantics(
                  button: true,
                  label: '$emoji 보내기',
                  excludeSemantics: true,
                  onTap: onPick == null ? null : () => onPick!(emoji),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onPick == null ? null : () => onPick!(emoji),
                    child: SizedBox(
                      width: 80,
                      height: 72,
                      child: Center(
                        child: Text(
                          emoji,
                          textScaler: TextScaler.noScaling,
                          style: const TextStyle(fontSize: 44, height: 1),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
      ],
    ),
  );
}
