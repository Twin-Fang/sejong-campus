import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../story_art.dart';
import '../story_filter.dart';
import 'story_tool_parts.dart';

/// 색 필터 고르기. 닫기를 누르면 들어오기 전의 필터로 돌아간다.
class StoryFilterTool extends StatefulWidget {
  const StoryFilterTool({
    super.key,
    required this.photo,
    required this.value,
    required this.onChanged,
    required this.onDone,
  });

  final StoryPhoto photo;
  final StoryFilter value;
  final ValueChanged<StoryFilter> onChanged;
  final VoidCallback onDone;

  @override
  State<StoryFilterTool> createState() => _StoryFilterToolState();
}

class _StoryFilterToolState extends State<StoryFilterTool> {
  late final StoryFilter _before;

  @override
  void initState() {
    super.initState();
    _before = widget.value;
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      StoryAct(
        '닫기',
        onTap: () {
          widget.onChanged(_before);
          widget.onDone();
        },
      ),
      StoryAct('완료', isMain: true, onTap: widget.onDone),
      Positioned(left: 0, right: 0, bottom: 112, child: StoryHint(widget.value.label)),
      Positioned(
        left: 0,
        right: 0,
        bottom: 27.5,
        height: 76,
        child: StoryCarousel(
          gap: 22,
          value: widget.value,
          onChanged: widget.onChanged,
          options: [
            for (final filter in StoryFilter.values) (value: filter, label: filter.label, builder: _sample(filter)),
          ],
        ),
      ),
    ],
  );

  Widget Function(bool isPicked) _sample(StoryFilter filter) => (isPicked) {
    final image = ClipOval(
      child: RawImage(
        image: widget.photo.image,
        width: isPicked ? 68 : 50,
        height: isPicked ? 68 : 50,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.medium,
      ),
    );
    return Container(
      width: isPicked ? 76 : 50,
      height: 76,
      alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, color: isPicked ? AppColors.onSolid : null),
      child: switch (filter.color) {
        null => image,
        final color => ColorFiltered(colorFilter: color, child: image),
      },
    );
  };
}

/// 배경색. 사진을 줄이거나 옮기면 뒤에 보인다.
class StoryBackgroundTool extends StatelessWidget {
  const StoryBackgroundTool({
    super.key,
    required this.photo,
    required this.art,
    required this.board,
    required this.onChanged,
    required this.onDone,
    required this.onDropper,
  });

  final StoryPhoto photo;
  final StoryArt art;

  /// 사진 판의 높이.
  final double board;
  final ValueChanged<StoryArt> onChanged;
  final VoidCallback onDone;
  final VoidCallback onDropper;

  /// 사진이 판을 다 덮고 있으면 고른 색이 보이게 조금 줄인다.
  static StoryArt paint(StoryArt art, StoryPhoto photo, Color color) => art.copyWith(
    background: color,
    photo: art.photo.scale < 1 || photo.isWide ? null : art.photo.copyWith(scale: .8),
  );

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      if (art.background != null || art.photo != StoryArt.photoHome)
        StoryAct('처음대로', onTap: () => onChanged(art.resetPhoto())),
      StoryAct('완료', isMain: true, onTap: onDone),
      if (art.photo.scale >= 1 && !photo.isWide)
        const Positioned(top: 62, left: 0, right: 0, child: StoryHint('사진을 줄이면 배경색이 보여요')),
      Positioned(
        left: 0,
        top: 209.5,
        child: StorySlider(
          label: '사진 크기',
          min: .2,
          max: 2,
          value: art.photo.scale,
          onChanged: (scale) => onChanged(art.copyWith(photo: art.photo.copyWith(scale: scale))),
        ),
      ),
      Positioned(
        left: 7.5,
        right: 7.5,
        top: board + 5,
        child: StoryPalette(
          isRound: true,
          value: art.background,
          onPicked: (color) => onChanged(paint(art, photo, color)),
          onDropper: onDropper,
        ),
      ),
    ],
  );
}
