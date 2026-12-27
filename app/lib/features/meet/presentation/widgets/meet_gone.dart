import 'package:flutter/material.dart';

import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/solid_scenes.dart';

/// 지워졌거나 함께하지 않는 약속을 열었을 때.
class MeetGone extends StatelessWidget {
  const MeetGone({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => MessageView(
    scene: SolidScene.lost,
    title: '약속을 찾지 못했어요',
    message: '지워졌거나 함께하지 않는 약속이에요.',
    actionLabel: '뒤로 가기',
    onAction: onClose,
  );
}
