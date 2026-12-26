import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/links/open_link.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../widgets/friend_code_view.dart';

/// 친구의 QR에 담긴 주소를 연 화면.
class FriendAddPage extends StatelessWidget {
  const FriendAddPage({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context) => BackScaffold(
    title: '친구 추가',
    body: Center(
      child: FriendCodeView(
        code: code,
        onClose: () => context.canPop() ? context.pop() : context.go('/'),
        onAdded: () => openInvited(context, '/friends'),
      ),
    ),
  );
}
