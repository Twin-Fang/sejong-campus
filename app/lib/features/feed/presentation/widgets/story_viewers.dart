import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../community/presentation/community_labels.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../domain/entities/feed_member.dart';
import '../../domain/entities/story_sticker.dart';
import '../../domain/repositories/feed_repository.dart';
import '../feed_tone.dart';
import '../providers/feed_data_providers.dart';
import '../story_ask.dart';
import 'feed_menu.dart';
import 'feed_sheet.dart';
import 'story_ring.dart';

/// 내 스토리 아래의 "12명이 봤어요". 누르면 스티커에 온 답과 본 사람이 나온다. [onOpen]은 창이 열린 동안 시간을 멈춘다.
class StoryViewersButton extends ConsumerStatefulWidget {
  const StoryViewersButton({
    super.key,
    required this.storyId,
    required this.stickers,
    required this.isOfficial,
    required this.onOpen,
  });

  static const _face = 32.0;
  static const _maxFaces = 3;

  final String storyId;
  final List<StorySticker> stickers;

  /// 내가 맡은 단체의 스토리인지.
  final bool isOfficial;
  final Future<void> Function(Future<void> Function() open) onOpen;

  @override
  ConsumerState<StoryViewersButton> createState() => StoryViewersButtonState();
}

class StoryViewersButtonState extends ConsumerState<StoryViewersButton> {
  static const _face = StoryViewersButton._face;

  String get storyId => widget.storyId;

  /// 답이 모이는 스티커.
  List<StorySticker> get _asked => widget.stickers.where((it) => it.isAsked).toList();

  /// 본 사람 창을 연다. 본 사람도 답할 스티커도 없으면 아무 일도 하지 않는다.
  void open() {
    final viewers = ref.read(storyViewersProvider(storyId)).value;
    if (viewers == null || viewers.isEmpty && _asked.isEmpty) return;
    widget.onOpen(
      () => showFeedSheet<void>(
        context,
        builder: (_) => _Viewers(storyId: storyId, asked: _asked, isOfficial: widget.isOfficial),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(storyViewersProvider(storyId));
    final viewers = async.value;
    final style = FeedText.s14.strong.tint(AppColors.onSolid);
    if (viewers == null || viewers.isEmpty && _asked.isEmpty) {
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
            if (faces.isNotEmpty)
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
            Text(viewers.isEmpty ? '답 보기' : '${viewers.length}명이 봤어요', style: style),
          ],
        ),
      ),
    );
  }
}

class _Viewers extends ConsumerWidget {
  const _Viewers({required this.storyId, required this.asked, required this.isOfficial});

  final String storyId;
  final List<StorySticker> asked;
  final bool isOfficial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewers = ref.watch(storyViewersProvider(storyId)).value ?? const [];
    // 답을 지우거나 차단하면 다른 스티커의 답과 본 사람도 바뀐다
    void again() {
      ref
        ..invalidate(stickerAnswersProvider)
        ..invalidate(storyViewersProvider(storyId));
      ref.read(storiesProvider.notifier).reloadStickers(storyId).ignore();
    }

    return SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const FeedSheetHandle(),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s16, AppSpace.s10, AppSpace.s16, AppSpace.s4),
            child: Semantics(
              header: true,
              child: Text(viewers.isEmpty ? '아직 본 사람이 없어요' : '${viewers.length}명이 봤어요', style: FeedText.s16.strong),
            ),
          ),
          Text(isOfficial ? '본 사람과 답은 운영자에게만 보여요.' : '본 사람과 답은 나만 볼 수 있어요.', style: FeedText.s12),
          Flexible(
            child: CustomScrollView(
              shrinkWrap: true,
              slivers: [
                const SliverToBoxAdapter(child: SizedBox(height: AppSpace.s12)),
                for (final sticker in asked)
                  SliverToBoxAdapter(
                    child: _StickerAnswers(storyId: storyId, sticker: sticker, onGone: again),
                  ),
                if (asked.isNotEmpty && viewers.isNotEmpty) const SliverToBoxAdapter(child: _Title('본 사람')),
                SliverList.builder(
                  itemCount: viewers.length,
                  itemBuilder: (_, index) {
                    final (:member, :viewedAt, :liked) = viewers[index];
                    return _Person(member, at: viewedAt, about: member.major, liked: liked);
                  },
                ),
                const SliverToBoxAdapter(child: SizedBox(height: AppSpace.s12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text, {this.count});

  final String text;
  final String? count;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.s16, AppSpace.s12, AppSpace.s16, AppSpace.s4),
    child: Semantics(
      header: true,
      child: Text.rich(
        TextSpan(
          text: text,
          style: FeedText.s16.strong,
          children: [
            if (count case final count?) TextSpan(text: '  $count', style: FeedText.s14.medium.tint(FeedTone.sub)),
          ],
        ),
      ),
    ),
  );
}

/// 스티커 하나의 결과와 답한 사람. [onGone]은 답을 지우거나 그 학생을 차단했을 때 부른다.
class _StickerAnswers extends ConsumerWidget {
  const _StickerAnswers({required this.storyId, required this.sticker, required this.onGone});

  final String storyId;
  final StorySticker sticker;
  final VoidCallback onGone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (storyId: storyId, stickerId: sticker.id), async = ref.watch(stickerAnswersProvider(key));
    final StorySticker(:type, :emoji, :options) = sticker;
    final answers = async.value, total = answers?.length ?? 0;
    final hasEmoji = type == StickerType.reaction || type == StickerType.slider;
    final name = sticker.text.isEmpty ? type.label : sticker.text;
    final average = type != StickerType.slider || total == 0
        ? ''
        : ', 평균 ${(answers!.fold(0, (sum, it) => sum + it.value!) / total).round()}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Title(
          hasEmoji ? '$emoji $name' : name,
          count: answers == null
              ? null
              : type == StickerType.question
              ? '답 $total개'
              : '$total명$average',
        ),
        if (answers == null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s8),
            child: async.hasError && !async.isLoading
                ? SectionFailed('답을 불러오지 못했어요.', onRetry: () => ref.invalidate(stickerAnswersProvider(key)))
                : const Skeleton(height: 40, radius: 12),
          )
        else ...[
          if (type == StickerType.poll)
            for (final (index, option) in options.indexed)
              _Share(option, count: answers.where((it) => it.value == index).length, total: total),
          if (total == 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.s16, AppSpace.s4, AppSpace.s16, AppSpace.s8),
              child: Text('답이 오면 여기에 모여요', style: FeedText.s14.tint(FeedTone.sub)),
            ),
          for (final answer in answers)
            _Person(
              answer.member,
              at: answer.createdAt,
              about: switch (type) {
                StickerType.poll => options.elementAtOrNull(answer.value!),
                StickerType.slider => '${answer.value}',
                StickerType.question => answer.content,
                _ => answer.member.major,
              },
              isContent: type == StickerType.question,
              onMenu: type != StickerType.question
                  ? null
                  : () => openFeedMenu(
                      context,
                      ref,
                      target: (kind: FeedTargetKind.answer, id: answer.id),
                      mine: false,
                      author: answer.member,
                      isRemovable: true,
                      onGone: onGone,
                    ),
            ),
        ],
      ],
    );
  }
}

/// 설문의 보기 하나와 고른 비율.
class _Share extends StatelessWidget {
  const _Share(this.option, {required this.count, required this.total});

  final String option;
  final int count;
  final int total;

  @override
  Widget build(BuildContext context) {
    final percent = sharePercent(count, total);
    return MergeSemantics(
      child: Container(
        margin: const EdgeInsets.fromLTRB(AppSpace.s16, 3, AppSpace.s16, 3),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: FeedTone.fill, borderRadius: BorderRadius.circular(20)),
        child: Stack(
          children: [
            Positioned.fill(
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: percent / 100,
                child: const ColoredBox(color: Color(0xFFC9D4FF)),
              ),
            ),
            Container(
              constraints: const BoxConstraints(minHeight: 40),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Row(
                spacing: AppSpace.s8,
                children: [
                  Expanded(child: Text(option, style: FeedText.s14)),
                  Text('$percent%', style: FeedText.s14.strong),
                  Text('$count명', style: FeedText.s14),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 본 사람이나 답한 사람 한 줄. [isContent]면 [about]이 적은 답이라 진하게 다 보인다.
class _Person extends StatelessWidget {
  const _Person(
    this.member, {
    required this.at,
    required this.about,
    this.liked = false,
    this.isContent = false,
    this.onMenu,
  });

  final FeedMember member;
  final DateTime at;
  final String? about;
  final bool liked;
  final bool isContent;
  final VoidCallback? onMenu;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s8),
    child: Row(
      children: [
        Expanded(
          child: MergeSemantics(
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
                      if (about case final about?)
                        Text(about, style: isContent ? FeedText.s14 : FeedText.s14.tint(FeedTone.sub)),
                    ],
                  ),
                ),
                Text(ago(at), style: FeedText.s12),
              ],
            ),
          ),
        ),
        if (onMenu case final onMenu?)
          IconButton(
            tooltip: '${member.name} 님의 답 더 보기',
            onPressed: onMenu,
            icon: const LineIcon(FeedGlyph.dots, size: 22, strokeWidth: 3, color: FeedTone.ink),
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
