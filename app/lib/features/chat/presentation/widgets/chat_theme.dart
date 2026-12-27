import 'package:flutter/material.dart';

/// 채팅 화면의 글자 모양. 기본 테마는 글자 사이를 조금 벌리는데, 채팅은 카카오톡처럼 벌리지 않는다.
class ChatTheme extends StatelessWidget {
  const ChatTheme({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(textTheme: theme.textTheme.apply(letterSpacingFactor: 0)),
      child: child,
    );
  }
}
