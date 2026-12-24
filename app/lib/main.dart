import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/intro/presentation/widgets/splash_overlay.dart';
import 'core/app_icon/app_icon.dart';
import 'core/settings/app_settings.dart';
import 'core/network/dio_provider.dart';
import 'core/network/session_store.dart';
import 'core/push/push_device.dart';
import 'core/theme/app_theme.dart';
import 'features/app_status/presentation/widgets/app_gate.dart';
import 'features/auth/domain/entities/avatar.dart';
import 'features/auth/presentation/providers/me_provider.dart';
import 'features/notifications/presentation/open_notification.dart';
import 'router/app_router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // 첫 화면부터 로그인 여부를 알 수 있게 저장된 값을 먼저 읽는다
  final (session, settings) = await (SessionStore.load(), AppSettings.load()).wait;
  final container = ProviderContainer(
    // 화면마다 다시 시도 버튼이 있어서 Riverpod의 자동 재시도는 끈다
    retry: (_, _) => null,
    overrides: [sessionStoreProvider.overrideWithValue(session), appSettingsProvider.overrideWithValue(settings)],
  );
  runApp(UncontrolledProviderScope(container: container, child: const SejongCampusApp()));
  // 고른 캐릭터를 앱 아이콘에 반영한다. 로그아웃하면 정문, 읽는 중이거나 못 읽었으면 그대로 둔다
  final appIcon = AppIcon();
  container.listen(meProvider, (_, me) {
    if (me.isLoading || me.hasError) return;
    final code = (me.value?.avatar ?? Avatar.gate).code;
    appIcon.avatar = code;
    unawaited(settings.setAvatar(code));
  }, fireImmediately: true);
  // 첫 화면이 늦어지지 않게 화면을 띄운 뒤에 시작한다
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
    final settings = ref.watch(appSettingsProvider);
    final router = ref.watch(appRouterProvider);
    return ListenableBuilder(
      listenable: settings,
      builder: (_, _) => MaterialApp.router(
        title: '세종캠퍼스',
        debugShowCheckedModeBanner: false,
        locale: const Locale('ko'),
        supportedLocales: const [Locale('ko')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: lightTheme,
        darkTheme: darkTheme,
        themeMode: settings.themeMode,
        // 섞는 동안 뒤에 살아 있는 탭까지 매 장면 다시 그려 버벅인다
        themeAnimationStyle: AnimationStyle.noAnimation,
        routerConfig: router,
        builder: (context, child) => AnnotatedRegion(
          value: systemBarStyle(context),
          child: SplashOverlay(
            avatar: Avatar.of(settings.avatar),
            child: AppGate(child: child!),
          ),
        ),
      ),
    );
  }
}
