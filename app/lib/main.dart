import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/network/dio_provider.dart';
import 'core/network/session_store.dart';
import 'core/push/push_device.dart';
import 'core/theme/app_theme.dart';
import 'features/notifications/presentation/open_notification.dart';
import 'router/app_router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 첫 화면부터 로그인 여부를 알 수 있게 저장된 값을 먼저 읽는다
  final session = await SessionStore.load();
  final container = ProviderContainer(
    // 화면마다 다시 시도 버튼이 있어서 Riverpod의 자동 재시도는 끈다
    retry: (_, _) => null,
    overrides: [sessionStoreProvider.overrideWithValue(session)],
  );
  runApp(UncontrolledProviderScope(container: container, child: const SejongCampusApp()));
  // 권한 창이 첫 화면을 막지 않게 화면을 띄운 뒤에 시작한다
  unawaited(
    container
        .read(pushDeviceProvider)
        .start(onOpen: (data) => openNotification(container, container.read(appRouterProvider), data)),
  );
}

class SejongCampusApp extends ConsumerWidget {
  const SejongCampusApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: '세종캠퍼스',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
