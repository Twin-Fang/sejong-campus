import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/links/open_link.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../widgets/invitation_view.dart';

/// 팀 채팅방의 초대 링크를 연 화면.
class TeamJoinPage extends StatelessWidget {
  const TeamJoinPage({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context) => BackScaffold(
    title: '초대받은 채팅방',
    body: Center(
      child: InvitationView(
        code: code,
        onClose: () => context.canPop() ? context.pop() : context.go('/'),
        onJoined: (roomId) => openInvited(context, '/chat/$roomId'),
      ),
    ),
  );
}
