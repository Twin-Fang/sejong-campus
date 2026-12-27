import 'package:flutter/material.dart';

/// 스토리가 열리고 닫힐 때 돌아갈 동그라미의 자리. [id]는 학생이나 단체다.
class StorySpot extends StatefulWidget {
  const StorySpot({super.key, required this.id, required this.child});

  final String id;
  final Widget child;

  static final _spots = <_StorySpotState>{};

  /// 화면에 보이는 [id]의 동그라미. 없으면 null이다.
  static Rect? of(String id, Size screen) {
    for (final spot in _spots) {
      final box = spot.widget.id == id && spot.mounted ? spot.context.findRenderObject() : null;
      if (box is! RenderBox || !box.attached || !box.hasSize) continue;
      final rect = box.localToGlobal(Offset.zero) & box.size;
      if ((Offset.zero & screen).contains(rect.center)) return rect;
    }
    return null;
  }

  @override
  State<StorySpot> createState() => _StorySpotState();
}

class _StorySpotState extends State<StorySpot> {
  @override
  void initState() {
    super.initState();
    StorySpot._spots.add(this);
  }

  @override
  void dispose() {
    StorySpot._spots.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
