import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/links/open_link.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../widgets/meet_invitation_view.dart';

/// 약속의 초대 링크를 연 화면.
class MeetJoinPage extends StatelessWidget {
  const MeetJoinPage({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context) => BackScaffold(
    title: '초대받은 약속',
    body: Center(
      child: MeetInvitationView(
        code: code,
        onClose: () => context.canPop() ? context.pop() : context.go('/'),
        onJoined: (meetId) => openInvited(context, '/meets/$meetId'),
      ),
    ),
  );
}
