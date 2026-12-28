import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../story_art.dart';
import '../story_stickers.dart';
import 'story_tool_parts.dart';

/// 프레임 아래에 글을 쓴다. 글은 사진 위에 그린 것이 보이고 여기는 커서만 보인다.
class StoryFrameTool extends StatelessWidget {
  const StoryFrameTool({
    super.key,
    required this.item,
    required this.controller,
    required this.scale,
    required this.onChanged,
    required this.onClose,
    required this.onDone,
  });

  final StoryItem item;
  final TextEditingController controller;

  /// 스토리 사진의 한 칸이 화면에서 차지하는 크기.
  final double scale;
  final ValueChanged<FrameLook> onChanged;
  final VoidCallback onClose;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final look = item.look as FrameLook;
    final spot = FrameLook.captionSpot.shift(item.at.center - look.size.center(Offset.zero));
    const size = FrameLook.captionSize;
    return Stack(
      children: [
        Positioned(
          left: spot.left * scale,
          top: spot.top * scale,
          width: spot.width * scale,
          height: spot.height * scale,
          child: MediaQuery.withNoTextScaling(
            child: Semantics(
              label: '프레임에 쓸 글',
              child: TextField(
                controller: controller,
                autofocus: true,
                inputFormatters: [LengthLimitingTextInputFormatter(FrameLook.captionLength)],
                onChanged: (text) => onChanged(look.write(text)),
                onSubmitted: (_) => onDone(),
                textInputAction: TextInputAction.done,
                style: StoryFont.basic.style(size * scale, Colors.transparent),
                strutStyle: StoryFont.basic.strut(size * scale),
                cursorColor: const Color(0xFF6D80FF),
                autocorrect: false,
                keyboardAppearance: Brightness.dark,
                decoration: InputDecoration.collapsed(
                  hintText: '글 쓰기...',
                  hintStyle: StoryFont.basic.style(size * scale, const Color(0xFF8E8E8E)),
                ),
              ),
            ),
          ),
        ),
        StoryAct('닫기', onTap: onClose),
        StoryAct('완료', isMain: true, onTap: onDone),
      ],
    );
  }
}
