import 'package:flutter/widgets.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/game.dart';

// 판의 색은 웹의 Stage.tsx, game.module.css와 같다

/// 사다리에서 사람마다 다른 색.
const personColors = [
  Color(0xFFA60028),
  Color(0xFF135FCD),
  Color(0xFF00745F),
  Color(0xFFB7791F),
  Color(0xFF6D50CB),
  Color(0xFF3C4654),
];

/// 룰렛의 칸.
const sliceColors = [
  Color(0xFFF7CCD5),
  Color(0xFFCFE0FA),
  Color(0xFFBFEEDD),
  Color(0xFFFBE08A),
  Color(0xFFDDD3FB),
  Color(0xFFD9DDE3),
];

const confettiColors = [
  Color(0xFFA60028),
  Color(0xFF135FCD),
  Color(0xFF00745F),
  Color(0xFFB7791F),
  Color(0xFF6D50CB),
  Color(0xFFF5A300),
];

/// 뚜껑 덮은 접시. 종류마다 다르다.
const lidColors = ['#c3002f', '#e2703a', '#8a5a2b', '#135fcd', '#00745f', '#6d50cb', '#5b6572'];

/// 색 바탕 위의 글자.
const inkColor = Color(0xFF1A1C20);
const softInkColor = Color(0xFF4A4F57);
const reelInkColor = Color(0xFF5B6572);

extension GameTone on GameType {
  /// 처음 화면의 카드와 채팅방의 카드, 저장한 그림의 바탕.
  Color get tone => switch (this) {
    GameType.lunch => AppColors.artYellow,
    GameType.ladder => const Color(0xFFCFE0FA),
    GameType.wheel => AppColors.artPurple,
  };
}
