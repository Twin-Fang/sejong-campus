import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/back_scaffold.dart';
import '../widgets/club_form.dart' show leaveTo;
import '../widgets/club_invitation_view.dart';

/// 동아리의 초대 링크를 연 화면.
class ClubJoinPage extends StatelessWidget {
  const ClubJoinPage({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context) => BackScaffold(
    title: '초대받은 동아리',
    body: Center(
      child: ClubInvitationView(
        code: code,
        onClose: () => leaveTo(context, '/clubs'),
        onOpen: (clubId) => context.pushReplacement('/clubs/$clubId'),
      ),
    ),
  );
}
