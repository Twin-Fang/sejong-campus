import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/dio_provider.dart';
import '../../../core/theme/app_space.dart';
import '../../../core/widgets/app_bottom_sheet.dart';
import '../../../core/widgets/app_button.dart';
import '../../../router/locations.dart';

/// 로그인해야 보이는 화면을 연다. 로그인 전이면 로그인부터 한다.
void pushAfterLogin(BuildContext context, WidgetRef ref, String location) {
  final router = GoRouter.of(context);
  void open() => router.push(location);
  ref.read(sessionStoreProvider).isLoggedIn ? open() : router.push(loginLocation(), extra: open);
}

/// 로그인해야 할 수 있는 일을 눌렀을 때, 보던 화면 위에서 까닭을 알리고 로그인으로 잇는다.
/// 로그인을 마치면 보던 화면으로 돌아와 [onLoggedIn]을 부른다. 그만두면 부르지 않는다.
Future<void> askLogin(
  BuildContext context, {
  required String title,
  required String message,
  required VoidCallback onLoggedIn,
}) async {
  final router = GoRouter.of(context);
  final agreed = await showAppBottomSheet<bool>(
    context,
    builder: (context) {
      final textTheme = Theme.of(context).textTheme;
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: textTheme.titleLarge),
            const SizedBox(height: AppSpace.s8),
            Text(message, style: textTheme.bodyMedium),
            const SizedBox(height: AppSpace.s24),
            AppButton(label: '로그인하기', onPressed: () => Navigator.pop(context, true)),
          ],
        ),
      );
    },
  );
  if (agreed ?? false) router.push(loginLocation(), extra: onLoggedIn);
}
