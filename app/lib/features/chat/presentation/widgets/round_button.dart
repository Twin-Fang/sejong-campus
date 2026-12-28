import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../chat_sizes.dart';

/// 대화방에 떠 있는 동그란 단추의 모양. 머리줄의 뒤로와 방 정보, 맨 아래로 가기가 같이 쓴다.
ButtonStyle roundButtonStyle(BuildContext context, {double size = ChatSize.button}) => IconButton.styleFrom(
  fixedSize: Size.square(size),
  minimumSize: Size.zero,
  padding: EdgeInsets.zero,
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  backgroundColor: context.colors.bgFloating,
  shadowColor: context.colors.shadow,
  elevation: 3,
  side: BorderSide(color: context.colors.strokeWeak),
);
