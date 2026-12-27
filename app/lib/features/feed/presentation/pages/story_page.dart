import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../community/presentation/community_tab.dart';
import '../../../community/presentation/widgets/community_gate.dart';
import '../../domain/entities/story.dart';
import '../providers/feed_data_providers.dart';
import '../feed_tone.dart';
import '../widgets/story_spot.dart';
import '../widgets/story_student.dart';

/// 이만큼 끌어 내리거나 이만큼 빠르게 밀면 닫는다.
const _closeAt = 120.0;
const _fling = 600.0;

/// 스토리 보기. [memberId]의 것부터 열고, 옆으로 밀면 다음 학생이다. 내 스토리는 혼자 연다.
/// [storyId]는 먼저 볼 스토리다. 채팅의 스토리 답장에서 온다.
class StoryPage extends StatelessWidget {
  const StoryPage({super.key, required this.memberId, this.storyId});

  final String memberId;
  final String? storyId;

  @override
  Widget build(BuildContext context) => CommunityGate(
    frame: (body) => BackScaffold(body: body),
    builder: (_) => _Stories(memberId, storyId),
  );
}

class _Stories extends ConsumerStatefulWidget {
  const _Stories(this.memberId, this.storyId);

  final String memberId;
  final String? storyId;

  @override
  ConsumerState<_Stories> createState() => _StoriesState();
}

class _StoriesState extends ConsumerState<_Stories> with SingleTickerProviderStateMixin {
  /// 연 때의 차례. 보는 동안 본 것이 뒤로 가도 바뀌지 않게 따로 둔다.
  List<StoryGroup>? _groups;
  PageController? _pages;
  int _page = 0;
  bool _isSwiping = false;

  /// 아래로 끌어 닫는 거리. 옆으로도 손을 따라간다.
  Offset _drag = Offset.zero;

  /// 놓은 뒤 제자리로 돌아가는 진행.
  late final AnimationController _back = AnimationController(vsync: this)
    ..addListener(() => setState(() => _drag = _from * _back.value));
  Offset _from = Offset.zero;

  /// 위로 민 횟수. 보고 있는 학생의 답장 칸이나 본 사람을 연다.
  final _raised = ValueNotifier(0);

  Animation<double>? _route;

  @override
  void initState() {
    super.initState();
    // 앞서 받은 목록에 이 학생이 없으면 그사이 올린 것일 수 있어 다시 받는다
    if (_find(ref.read(storiesProvider).value) < 0) Future.microtask(() => ref.invalidate(storiesProvider));
  }

  @override
  void dispose() {
    _pages?.dispose();
    _back.dispose();
    _raised.dispose();
    super.dispose();
  }

  int _find(List<StoryGroup>? groups) =>
      groups?.indexWhere(
        (group) =>
            group.author.id == widget.memberId &&
            (widget.storyId == null || group.stories.any((story) => story.id == widget.storyId)),
      ) ??
      -1;

  void _open(List<StoryGroup> found) {
    final first = found[_find(found)];
    _groups = first.isMyOwn ? [first] : found.where((group) => !group.isMyOwn).toList();
    _page = _find(_groups);
    _pages = PageController(initialPage: _page);
  }

  void _close() {
    if (!mounted) return;
    context.canPop() ? context.pop() : context.go(CommunityTab.feed.path);
  }

  void _move(int page) {
    if (page < 0) return;
    if (page >= _groups!.length) return _close();
    final duration = AppMotion.of(context, AppMotion.normal);
    duration == Duration.zero
        ? _pages!.jumpToPage(page)
        : _pages!.animateToPage(page, duration: duration, curve: AppMotion.enter);
  }

  void _onDragUpdate(DragUpdateDetails details) {
    final moved = _drag + details.delta;
    // 위로는 따라가지 않는다. 내려온 만큼만 옆으로 움직인다
    setState(() => _drag = moved.dy <= 0 ? Offset.zero : moved);
  }

  void _onDragEnd(DragEndDetails details) {
    final speed = details.velocity.pixelsPerSecond.dy;
    if (_drag == Offset.zero) {
      if (speed < -_fling) _raised.value++;
      return;
    }
    if (_drag.dy > _closeAt || speed > _fling) return _close();
    _from = _drag;
    _back
      ..value = 1
      ..animateTo(0, duration: AppMotion.of(context, AppMotion.fast), curve: AppMotion.standard);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context)?.animation;
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    if (notification is ScrollStartNotification) setState(() => _isSwiping = true);
    if (notification is ScrollEndNotification) setState(() => _isSwiping = false);
    return false;
  }

  @override
  Widget build(BuildContext context) => _StoryFrame(
    route: _route,
    drag: _drag,
    spotId: _groups == null ? widget.memberId : _groups![_page].author.id,
    child: _body(context),
  );

  Widget _body(BuildContext context) {
    final async = ref.watch(storiesProvider);
    if (_groups == null) {
      final found = async.isLoading ? null : async.value;
      if (_find(async.value) >= 0) {
        _open(async.value!);
      } else if (async.hasError && !async.isLoading) {
        return BackScaffold(
          body: MessageView.error(
            async.error!,
            title: '스토리를 불러오지 못했어요',
            onRetry: () => ref.invalidate(storiesProvider),
          ),
        );
      } else if (found != null) {
        return BackScaffold(
          body: MessageView(
            scene: SolidScene.lost,
            title: '스토리를 찾지 못했어요',
            message: '올린 지 24시간이 지났거나 볼 수 없는 스토리예요.',
            actionLabel: '피드로 가기',
            onAction: () => context.go(CommunityTab.feed.path),
          ),
        );
      } else {
        return const Scaffold(
          backgroundColor: FeedTone.night,
          body: Center(child: CircularProgressIndicator(color: AppColors.onSolid)),
        );
      }
    }
    final groups = _groups!;
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: GestureDetector(
        excludeFromSemantics: true,
        onVerticalDragUpdate: _onDragUpdate,
        onVerticalDragEnd: _onDragEnd,
        onVerticalDragCancel: () => setState(() => _drag = Offset.zero),
        child: NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: PageView.builder(
            controller: _pages,
            // 옆 학생의 사진을 미리 받아 넘길 때 비어 보이지 않게 한다
            allowImplicitScrolling: true,
            itemCount: groups.length,
            onPageChanged: (page) => setState(() => _page = page),
            itemBuilder: (_, index) => _CubeFace(
              pages: _pages!,
              index: index,
              child: StoryStudent(
                key: ValueKey(groups[index].author.id),
                group: groups[index],
                storyId: widget.storyId,
                active: index == _page && !_isSwiping && _drag == Offset.zero,
                raised: _raised,
                onNext: () => _move(index + 1),
                onPrevious: index == 0 ? null : () => _move(index - 1),
                onClose: _close,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 정육면체의 한 면. 옆으로 밀면 다음 학생과 맞닿은 모서리를 축으로 돌아간다. "동작 줄이기"면 돌지 않는다.
class _CubeFace extends StatelessWidget {
  const _CubeFace({required this.pages, required this.index, required this.child});

  /// 멀리 있는 쪽이 작아지는 정도와, 옆을 볼수록 어두워지는 정도.
  static const _depth = .0012;
  static const _dim = .6;

  final PageController pages;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (AppMotion.of(context, AppMotion.normal) == Duration.zero) return child;
    return AnimatedBuilder(
      animation: pages,
      child: child,
      builder: (_, child) {
        final page = pages.position.haveDimensions ? pages.page! : pages.initialPage.toDouble();
        final turned = (index - page).clamp(-1.0, 1.0);
        return Transform(
          alignment: turned > 0 ? Alignment.centerLeft : Alignment.centerRight,
          transform: Matrix4.identity()
            ..setEntry(3, 2, _depth)
            ..rotateY(-turned * pi / 2),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(color: Colors.black.withValues(alpha: turned.abs() * _dim)),
            child: child,
          ),
        );
      },
    );
  }
}

/// 스토리 화면의 자리. 열 때는 그 사람의 동그라미에서 커지고, 끌면 손을 따라 작아지고, 닫으면 동그라미로 줄어든다.
/// 동그라미가 화면에 없으면 가운데에서 옅어진다.
class _StoryFrame extends StatelessWidget {
  const _StoryFrame({required this.route, required this.drag, required this.spotId, required this.child});

  static const _radius = 24.0;

  final Animation<double>? route;
  final Offset drag;
  final String spotId;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: route ?? kAlwaysCompleteAnimation,
    child: child,
    builder: (context, child) {
      final full = MediaQuery.sizeOf(context);
      final at = AppMotion.standard.transform((route?.value ?? 1).clamp(0, 1));
      final pulled = (drag.dy / full.height).clamp(.0, 1.0);
      final small = 1 - pulled * .6;
      // 손가락이 닿은 사진이 손을 따라오도록 위쪽 가운데를 붙잡고 줄인다
      final held = Rect.fromLTWH(
        drag.dx + full.width * (1 - small) / 2,
        drag.dy,
        full.width * small,
        full.height * small,
      );
      final spot = at == 1 ? null : StorySpot.of(spotId, full);
      final rect = at == 1
          ? held
          : Rect.lerp(
              spot ?? Rect.fromCenter(center: held.center, width: held.width * .7, height: held.height * .7),
              held,
              at,
            )!;
      final isWhole = at == 1 && drag == Offset.zero;
      final radius = spot == null ? _radius : _radius + (spot.width / 2 - _radius) * (1 - at);
      return Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: ColoredBox(color: Colors.black.withValues(alpha: isWhole ? 1 : at * (1 - pulled) * .7)),
            ),
          ),
          Positioned.fromRect(
            rect: rect,
            child: Opacity(
              // 동그라미에 다 와 갈 때 옅어지며 넘겨준다
              opacity: (at / (spot == null ? .8 : .25)).clamp(0, 1),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(isWhole ? 0 : radius),
                child: OverflowBox(
                  minWidth: full.width,
                  maxWidth: full.width,
                  minHeight: full.height,
                  maxHeight: full.height,
                  child: Transform.scale(scale: rect.width / full.width, child: child),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}
