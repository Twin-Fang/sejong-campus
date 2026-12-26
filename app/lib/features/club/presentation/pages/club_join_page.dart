import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/links/open_link.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../widgets/club_form.dart' show leaveTo;
import '../widgets/club_invitation_view.dart';

/// 동아리의 초대 링크([code])를 열거나, 내 가입 신청의 결과 알림([clubId])에서 연 화면.
class ClubJoinPage extends StatelessWidget {
  const ClubJoinPage({super.key, this.code, this.clubId});

  final String? code;
  final String? clubId;

  @override
  Widget build(BuildContext context) => BackScaffold(
    title: '초대받은 동아리',
    body: Center(
      child: ClubInvitationView(
        code: code,
        clubId: clubId,
        onClose: () => leaveTo(context, '/clubs'),
        onOpen: (path) => path == myClubsPath ? context.go(path) : openInvited(context, path),
      ),
    ),
  );
}
