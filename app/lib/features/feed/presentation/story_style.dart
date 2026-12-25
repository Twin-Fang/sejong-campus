import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_font.dart';

/// 스토리 화면의 어두운 바탕. 사진 말고는 이 색 위에 흰 글자를 둔다.
const storyBackground = Color(0xFF1A1C20);

/// 사진 위에 얹는 한마디. 밝은 사진에서도 읽히게 그림자를 둔다.
const storyTextStyle = TextStyle(
  fontSize: AppFont.s22,
  height: 1.4,
  fontWeight: AppFont.bold,
  color: AppColors.onSolid,
  shadows: [Shadow(color: Color(0x99000000), blurRadius: 12)],
);

/// 위쪽 글자가 읽히게 사진 위를 어둡게 한다.
class StoryShade extends StatelessWidget {
  const StoryShade({super.key});

  @override
  Widget build(BuildContext context) => const Positioned(
    top: 0,
    left: 0,
    right: 0,
    height: 200,
    child: IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x99000000), Color(0x00000000)],
          ),
        ),
      ),
    ),
  );
}
