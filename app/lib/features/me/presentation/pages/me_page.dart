import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../auth/auth_providers.dart';

class MePage extends ConsumerWidget {
  const MePage({super.key});

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    // 로그아웃하면 이 화면이 닫히므로 라우터를 먼저 잡아 둔다
    final router = GoRouter.of(context);
    try {
      await ref.read(authRepositoryProvider).logout();
    } on AppException {
      // 서버에 닿지 못해도 이 기기의 로그인은 지워진다
    }
    router.go('/');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MessageView(message: '내 정보 화면을 준비하고 있어요.', actionLabel: '로그아웃', onAction: () => _logout(context, ref));
  }
}
