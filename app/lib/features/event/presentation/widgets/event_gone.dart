import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/solid_scenes.dart';

/// 없는 행사이거나 맡지 않은 행사를 열었을 때.
class EventGone extends StatelessWidget {
  const EventGone({super.key, this.title = '행사를 찾지 못했어요', this.message = '주소를 다시 확인하거나 다른 행사를 찾아보세요.'});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => MessageView(
    scene: SolidScene.lost,
    title: title,
    message: message,
    actionLabel: '행사 보기',
    onAction: () => context.pushReplacement('/events'),
  );
}
