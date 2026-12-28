import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../friend/domain/entities/friend.dart';
import '../../../friend/friend_providers.dart';
import '../feed_tone.dart';
import '../story_ask.dart';
import 'story_ask_tool.dart';
import 'story_ring.dart';
import 'story_tool_parts.dart';

/// 언급할 친구를 고른다. [taken]은 이미 언급한 친구다.
class StoryMentionTool extends ConsumerStatefulWidget {
  const StoryMentionTool({
    super.key,
    required this.look,
    required this.taken,
    required this.onChanged,
    required this.onClose,
    required this.onDone,
  });

  final AskLook look;
  final Set<String> taken;
  final ValueChanged<AskLook> onChanged;
  final VoidCallback onClose;
  final VoidCallback onDone;

  @override
  ConsumerState<StoryMentionTool> createState() => _StoryMentionToolState();
}

class _StoryMentionToolState extends ConsumerState<StoryMentionTool> {
  static const _top = 239.5;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final look = widget.look, hasPicked = look.memberId != null;
    return Stack(
      children: [
        const Positioned.fill(child: StoryVeil()),
        Positioned(
          top: 48,
          left: 12,
          right: 12,
          height: _top - 48,
          child: Center(child: hasPicked ? AskPicture(look) : const StoryHint('언급할 친구를 골라 주세요')),
        ),
        StoryAct('닫기', onTap: widget.onClose),
        if (hasPicked) ...[
          Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: StoryRestyle(look, onChanged: widget.onChanged),
            ),
          ),
          StoryAct('완료', isMain: true, onTap: widget.onDone),
        ],
        Positioned(top: _top, left: 0, right: 0, bottom: 0, child: _panel()),
      ],
    );
  }

  Widget _panel() {
    final friends = ref.watch(friendsProvider), media = MediaQuery.of(context);
    final below = media.viewInsets.bottom > 0 ? media.viewInsets.bottom : media.viewPadding.bottom;
    Widget note(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 32, 16, 0),
      child: Text(text, textAlign: TextAlign.center, style: FeedText.s16),
    );
    return Material(
      color: Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: (query) => setState(() => _query = query.trim().toLowerCase()),
              style: FeedText.s16,
              cursorColor: FeedTone.ink,
              autocorrect: false,
              decoration: InputDecoration(
                hintText: '이름으로 찾기',
                hintStyle: FeedText.s16.tint(FeedTone.sub),
                isDense: true,
                filled: true,
                fillColor: FeedTone.fill,
                contentPadding: const EdgeInsets.symmetric(vertical: 9),
                prefixIcon: const Center(
                  widthFactor: 1,
                  child: LineIcon(
                    'M10.5 4a6.5 6.5 0 1 0 0 13a6.5 6.5 0 1 0 0-13M15.5 15.5 20 20',
                    size: 18,
                    color: FeedTone.sub,
                  ),
                ),
                prefixIconConstraints: const BoxConstraints(minWidth: 42),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
          ),
          Expanded(
            child: switch (friends) {
              AsyncValue(:final value?) when value.isEmpty => note('친구를 추가하면 여기에서 언급할 수 있어요.'),
              AsyncValue(:final value?) => _list(
                [
                  for (final friend in value)
                    if (friend.name.toLowerCase().contains(_query)) friend,
                ],
                below,
                note,
              ),
              AsyncValue(hasError: true, isLoading: false) => Padding(
                padding: const EdgeInsets.all(16),
                child: SectionFailed('친구를 불러오지 못했어요.', onRetry: () => ref.invalidate(friendsProvider)),
              ),
              _ => ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (var index = 0; index < 4; index++)
                    const Padding(padding: EdgeInsets.symmetric(vertical: 6), child: Skeleton(height: 60, radius: 12)),
                ],
              ),
            },
          ),
        ],
      ),
    );
  }

  Widget _list(List<Friend> friends, double below, Widget Function(String text) note) => friends.isEmpty
      ? note('이름을 다시 확인해 주세요.')
      : ListView.builder(
          padding: EdgeInsets.only(bottom: 20 + below),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          itemCount: friends.length,
          itemBuilder: (_, index) => _row(friends[index]),
        );

  Widget _row(Friend friend) {
    final isPicked = friend.memberId == widget.look.memberId, isTaken = widget.taken.contains(friend.memberId);
    return Semantics(
      button: true,
      selected: isPicked,
      enabled: !isTaken,
      child: InkWell(
        onTap: isTaken
            ? null
            : () {
                AppHaptics.select();
                widget.onChanged(widget.look.copyWith(memberId: friend.memberId, name: friend.name));
              },
        child: Opacity(
          opacity: isTaken ? .5 : 1,
          child: Container(
            constraints: const BoxConstraints(minHeight: 72),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              spacing: 12,
              children: [
                RoundFace(friend.avatar, size: 60),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(friend.name, style: FeedText.s16.strong.copyWith(fontSize: 15)),
                      Text(isTaken ? '이미 언급했어요' : friend.about, style: FeedText.s14.tint(FeedTone.sub)),
                    ],
                  ),
                ),
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isPicked ? FeedTone.go : null,
                    border: Border.all(color: isPicked ? FeedTone.go : const Color(0xFFB2B2B2), width: 1.5),
                  ),
                  child: isPicked ? const LineIcon(FeedGlyph.check, size: 14, color: AppColors.onSolid) : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
