import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../community/presentation/community_labels.dart';
import '../../domain/entities/story.dart';
import '../feed_tone.dart';
import '../providers/feed_data_providers.dart';
import 'feed_sheet.dart';
import 'story_ring.dart';

/// 내 스토리 아래의 "12명이 봤어요". 누르면 본 사람이 나온다. [onOpen]은 창이 열린 동안 시간을 멈춘다.
class StoryViewersButton extends ConsumerStatefulWidget {
  const StoryViewersButton({super.key, required this.storyId, required this.isOfficial, required this.onOpen});

  static const _face = 32.0;
  static const _maxFaces = 3;

  final String storyId;

  /// 내가 맡은 단체의 스토리인지.
  final bool isOfficial;
  final Future<void> Function(Future<void> Function() open) onOpen;

  @override
  ConsumerState<StoryViewersButton> createState() => StoryViewersButtonState();
}

class StoryViewersButtonState extends ConsumerState<StoryViewersButton> {
  static const _face = StoryViewersButton._face;

  String get storyId => widget.storyId;

  /// 본 사람 창을 연다. 아직 없으면 아무 일도 하지 않는다.
  void open() {
    final viewers = ref.read(storyViewersProvider(storyId)).value;
    if (viewers == null || viewers.isEmpty) return;
    widget.onOpen(() => showFeedSheet<void>(context, builder: (_) => _Viewers(viewers, isOfficial: widget.isOfficial)));
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(storyViewersProvider(storyId));
    final viewers = async.value;
    final style = FeedText.s14.strong.tint(AppColors.onSolid);
    if (viewers == null || viewers.isEmpty) {
      final text = viewers != null
          ? '누가 봤는지 여기에 나와요'
          : async.hasError && !async.isLoading
          ? '본 사람 다시 불러오기'
          : '';
      return Align(
        alignment: Alignment.centerLeft,
        child: viewers == null
            ? TextButton(
                onPressed: () => ref.invalidate(storyViewersProvider(storyId)),
                child: Text(text, style: style),
              )
            : Padding(
                padding: const EdgeInsets.symmetric(vertical: 13),
                child: Text(text, style: style),
              ),
      );
    }
    final faces = viewers.take(StoryViewersButton._maxFaces).toList();
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton(
        onPressed: open,
        style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(44, 44)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpace.s10,
          children: [
            SizedBox(
              width: _face + (faces.length - 1) * _face * .6,
              height: _face,
              child: Stack(
                children: [
                  for (final (index, viewer) in faces.indexed)
                    Positioned(
                      left: index * _face * .6,
                      child: RoundFace(viewer.member.avatar, size: _face),
                    ),
                ],
              ),
            ),
            Text('${viewers.length}명이 봤어요', style: style),
          ],
        ),
      ),
    );
  }
}

class _Viewers extends StatelessWidget {
  const _Viewers(this.viewers, {required this.isOfficial});

  final List<StoryViewer> viewers;
  final bool isOfficial;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const FeedSheetHandle(),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s16, AppSpace.s10, AppSpace.s16, AppSpace.s4),
          child: Semantics(header: true, child: Text('${viewers.length}명이 봤어요', style: FeedText.s16.strong)),
        ),
        Text(isOfficial ? '본 사람은 운영자에게만 보여요.' : '본 사람은 나만 볼 수 있어요.', style: FeedText.s12),
        Flexible(
          child: ListView.builder(
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s12),
            itemCount: viewers.length,
            itemBuilder: (_, index) {
              final (:member, :viewedAt, :liked) = viewers[index];
              return MergeSemantics(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
                  child: Row(
                    spacing: AppSpace.s12,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          RoundFace(member.avatar, size: 44),
                          if (liked) const Positioned(right: -4, bottom: -4, child: _Liked()),
                        ],
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(member.name, style: FeedText.s14.strong),
                            if (member.major case final major?) Text(major, style: FeedText.s14.tint(FeedTone.sub)),
                          ],
                        ),
                      ),
                      Text(ago(viewedAt), style: FeedText.s12),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}

/// 하트를 누른 사람의 얼굴에 붙는 작은 하트.
class _Liked extends StatelessWidget {
  const _Liked();

  @override
  Widget build(BuildContext context) => Semantics(
    label: '좋아요를 눌렀어요',
    child: Container(
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: AppColors.onSolid, shape: BoxShape.circle),
      child: const LineIcon(FeedGlyph.heart, size: 14, color: FeedTone.like, filled: true),
    ),
  );
}
