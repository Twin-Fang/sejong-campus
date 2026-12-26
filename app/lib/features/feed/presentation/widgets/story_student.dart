import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/new_id.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/content_menu.dart';
import '../../../official/presentation/providers/official_data_providers.dart';
import '../../../official/presentation/widgets/uploaded_by.dart';
import '../../domain/entities/story.dart';
import '../../domain/repositories/feed_repository.dart';
import '../../feed_providers.dart';
import '../feed_labels.dart';
import '../providers/feed_data_providers.dart';
import '../story_style.dart';
import 'feed_menu.dart';
import 'member_head.dart';
import 'story_picture.dart';
import 'story_viewers.dart';

/// 사진 한 장이 머무는 시간.
const _stay = Duration(seconds: 5);

/// 아래 줄(답장, 본 사람)의 높이.
const _footer = 72.0;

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
    required this.onNext,
    required this.onPrevious,
    required this.onClose,
  });

  final StoryGroup group;

  /// 먼저 볼 스토리. 이 학생의 것이 아니거나 null이면 아직 안 본 것부터 본다.
  final String? storyId;
  final bool active;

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

  void _onTap(TapUpDetails details) {
    if (_focus.hasFocus) return _focus.unfocus();
    details.localPosition.dx < context.size!.width * .3 ? _previous() : _next();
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

  Future<void> _send() async {
    setState(() => _isSending = true);
    final router = GoRouter.of(context);
    String? room;
    final sent = await attempt(
      context,
      () async => room = await ref.read(feedRepositoryProvider).replyStory(_story.id, _replyId, _reply.text),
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
    final media = MediaQuery.of(context);
    final isHeld = _pauses.contains(_Pause.hold);
    Widget chrome(Widget child) => IgnorePointer(
      ignoring: isHeld,
      child: AnimatedOpacity(opacity: isHeld ? 0 : 1, duration: AppMotion.of(context, AppMotion.fast), child: child),
    );
    return Scaffold(
      backgroundColor: storyBackground,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          Positioned.fill(
            bottom: _footer + media.viewPadding.bottom,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(AppRadius.r4)),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Semantics(
                    label:
                        '${authorLabel(group.author)}의 스토리 ${group.stories.length}장 가운데 ${_index + 1}번째. ${story.content}',
                    onTapHint: '다음 사진 보기',
                    onTap: _next,
                    customSemanticsActions: {const CustomSemanticsAction(label: '이전 사진 보기'): _previous},
                    child: GestureDetector(
                      excludeFromSemantics: true,
                      behavior: HitTestBehavior.opaque,
                      onTapUp: _onTap,
                      onLongPressStart: (_) => _pause(_Pause.hold, true),
                      onLongPressEnd: (_) => _pause(_Pause.hold, false),
                      onLongPressCancel: () => _pause(_Pause.hold, false),
                      child: ColoredBox(color: Colors.black, child: _picture(photo, story)),
                    ),
                  ),
                  chrome(const Stack(children: [StoryShade()])),
                  if (story.content.isNotEmpty)
                    Positioned(
                      left: AppSpace.s20,
                      right: AppSpace.s20,
                      bottom: AppSpace.s24,
                      child: IgnorePointer(
                        child: ExcludeSemantics(
                          child: chrome(
                            Text(
                              keepWords(story.content),
                              style: storyTextStyle,
                              textScaler: media.textScaler.clamp(maxScaleFactor: 1.6),
                            ),
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    top: media.viewPadding.top + AppSpace.s4,
                    left: 0,
                    right: 0,
                    child: chrome(_header(story)),
                  ),
                  if (isHeld)
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(AppSpace.s16),
                        decoration: const BoxDecoration(color: Color(0x99000000), shape: BoxShape.circle),
                        child: const LineIcon('M9 6v12M15 6v12', size: 36, color: AppColors.onSolid, strokeWidth: 3.4),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Positioned(
            left: AppSpace.s16,
            right: AppSpace.s16,
            bottom: max(media.viewPadding.bottom, media.viewInsets.bottom),
            child: chrome(
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: _footer),
                child: Center(
                  heightFactor: 1,
                  child: group.mine
                      ? StoryViewersButton(
                          storyId: story.id,
                          isOfficial: group.author.official != null,
                          onOpen: _withSheet,
                        )
                      : group.friend
                      ? _replyField()
                      : null,
                ),
              ),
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
    final group = widget.group;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12),
          child: AnimatedBuilder(
            animation: _time,
            builder: (_, _) => Row(
              spacing: AppSpace.s4,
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
                      color: AppColors.onSolid,
                      backgroundColor: AppColors.onSolid.withValues(alpha: .4),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(left: AppSpace.s16, right: AppSpace.s4),
          child: Row(
            children: [
              Expanded(
                child: MemberHead(
                  member: group.author,
                  name: group.isMyOwn ? '내 스토리' : null,
                  about: ago(story.createdAt),
                  audience: story.audience,
                  color: AppColors.onSolid,
                ),
              ),
              IconButton(
                tooltip: '스토리 더 보기',
                onPressed: _openMenu,
                icon: const LineIcon(morePath, color: AppColors.onSolid, strokeWidth: 2.8),
              ),
              IconButton(
                tooltip: '닫기',
                onPressed: widget.onClose,
                icon: const LineIcon(closePath, color: AppColors.onSolid, strokeWidth: 2.4),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16),
          child: UploadedBy(story.uploader, color: AppColors.onSolid),
        ),
      ],
    );
  }

  Widget _replyField() {
    final style = Theme.of(context).textTheme.bodyLarge
        ?.copyWith(fontWeight: AppFont.regular, color: AppColors.onSolid);
    OutlineInputBorder border(double alpha) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.composer),
      borderSide: BorderSide(color: AppColors.onSolid.withValues(alpha: alpha), width: 1.5),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
      child: ValueListenableBuilder(
        valueListenable: _reply,
        builder: (_, value, _) => Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          spacing: AppSpace.s8,
          children: [
            Expanded(
              child: TextField(
                controller: _reply,
                focusNode: _focus,
                minLines: 1,
                maxLines: 4,
                maxLength: _maxReply,
                style: style,
                cursorColor: AppColors.onSolid,
                decoration: InputDecoration(
                  hintText: '답장을 적어 보세요',
                  hintStyle: style?.copyWith(color: AppColors.onSolid.withValues(alpha: .8)),
                  counterText: '',
                  isDense: true,
                  filled: true,
                  fillColor: storyBackground,
                  contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s14),
                  enabledBorder: border(.5),
                  focusedBorder: border(1),
                ),
              ),
            ),
            if (_focus.hasFocus || value.text.isNotEmpty)
              FilledButton(
                onPressed: _isSending || value.text.trim().isEmpty ? null : _send,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(72, 52),
                  shape: const StadiumBorder(),
                  disabledBackgroundColor: const Color(0xFF3A3D44),
                  disabledForegroundColor: AppColors.onSolid.withValues(alpha: .6),
                  textStyle: Theme.of(context).textTheme.labelLarge,
                ),
                child: const Text('보내기'),
              ),
          ],
        ),
      ),
    );
  }
}
