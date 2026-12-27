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
import '../story_style.dart';
import '../widgets/story_student.dart';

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

class _StoriesState extends ConsumerState<_Stories> {
  /// 연 때의 차례. 보는 동안 본 것이 뒤로 가도 바뀌지 않게 따로 둔다.
  List<StoryGroup>? _groups;
  PageController? _pages;
  int _page = 0;
  bool _isSwiping = false;

  /// 아래로 끌어 닫는 거리.
  double _drag = 0;

  @override
  void initState() {
    super.initState();
    // 앞서 받은 목록에 이 학생이 없으면 그사이 올린 것일 수 있어 다시 받는다
    if (_find(ref.read(storiesProvider).value) < 0) Future.microtask(() => ref.invalidate(storiesProvider));
  }

  @override
  void dispose() {
    _pages?.dispose();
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

  void _onDragEnd(DragEndDetails details) {
    final closes = _drag > 120 || (details.primaryVelocity ?? 0) > 700;
    closes ? _close() : setState(() => _drag = 0);
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    if (notification is ScrollStartNotification) setState(() => _isSwiping = true);
    if (notification is ScrollEndNotification) setState(() => _isSwiping = false);
    return false;
  }

  @override
  Widget build(BuildContext context) {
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
          backgroundColor: storyBackground,
          body: Center(child: CircularProgressIndicator(color: AppColors.onSolid)),
        );
      }
    }
    final groups = _groups!;
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: GestureDetector(
        excludeFromSemantics: true,
        onVerticalDragUpdate: (details) =>
            setState(() => _drag = (_drag + details.primaryDelta!).clamp(0, double.infinity)),
        onVerticalDragEnd: _onDragEnd,
        onVerticalDragCancel: () => setState(() => _drag = 0),
        child: AnimatedContainer(
          duration: _drag == 0 ? AppMotion.of(context, AppMotion.fast) : Duration.zero,
          transform: Matrix4.translationValues(0, _drag, 0),
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            child: PageView.builder(
              controller: _pages,
              // 옆 학생의 사진을 미리 받아 넘길 때 비어 보이지 않게 한다
              allowImplicitScrolling: true,
              itemCount: groups.length,
              onPageChanged: (page) => setState(() => _page = page),
              itemBuilder: (_, index) => StoryStudent(
                key: ValueKey(groups[index].author.id),
                group: groups[index],
                storyId: widget.storyId,
                active: index == _page && !_isSwiping && _drag == 0,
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
