import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/intro/presentation/widgets/gate_zoom.dart';
import 'features/intro/presentation/widgets/splash_overlay.dart';
import 'core/licenses/kakao_maps_license.dart';
import 'core/licenses/story_fonts_license.dart';
import 'core/links/invite_links.dart';
import 'core/push/push_system.dart';
import 'core/widgets/notice_toast.dart';
import 'features/notifications/presentation/providers/notifications_provider.dart';
import 'core/app_icon/app_icon.dart';
import 'core/settings/app_settings.dart';
import 'core/network/dio_provider.dart';
import 'core/network/session_store.dart';
import 'core/push/push_device.dart';
import 'core/theme/app_theme.dart';
import 'features/app_admin/presentation/admin_lock.dart';
import 'features/app_admin/presentation/widgets/admin_cover.dart';
import 'features/app_status/presentation/widgets/app_gate.dart';
import 'features/auth/domain/entities/avatar.dart';
import 'features/chat/presentation/providers/chat_rooms_provider.dart';
import 'features/auth/presentation/providers/me_provider.dart';
import 'features/event/presentation/providers/event_provider.dart';
import 'features/friend/friend_providers.dart';
import 'features/notifications/presentation/open_notification.dart';
import 'features/study_timer/presentation/providers/study_guard.dart';
import 'features/promotion/presentation/providers/promotion_provider.dart';
import 'router/app_router.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(kakaoMapsLicense);
  LicenseRegistry.addLicense(storyFontsLicense);
  final inviteLinks = InviteLinks();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // 첫 화면부터 로그인 여부를 알 수 있게 저장된 값을 먼저 읽는다
  final (session, settings) = await (SessionStore.load(), AppSettings.load()).wait;
  final container = ProviderContainer(
    // 화면마다 다시 시도 버튼이 있어서 Riverpod의 자동 재시도는 끈다
    retry: (_, _) => null,
    overrides: [sessionStoreProvider.overrideWithValue(session), appSettingsProvider.overrideWithValue(settings)],
  );
  runApp(UncontrolledProviderScope(container: container, child: const SejongCampusApp()));
  inviteLinks.start(container.read(appRouterProvider));
  // 고른 캐릭터를 앱 아이콘에 반영한다. 로그아웃하면 정문, 읽는 중이거나 못 읽었으면 그대로 둔다
  final appIcon = AppIcon();
  container.listen(meProvider, (_, me) {
    if (me.isLoading || me.hasError) return;
    appIcon.avatar = (me.value?.avatar.character ?? Avatar.gate).code;
  }, fireImmediately: true);
  // 어느 화면에 있어도 공부 타이머가 도는 동안 앱을 나갔는지 본다
  container.read(studyGuardProvider);
  // 알림함에서 읽으면 앱 아이콘의 수도 줄인다
  container.listen(unreadCountProvider, (_, count) {
    if (count.value case final count?) unawaited(setAppBadge(count));
  }, fireImmediately: true);
  // 첫 화면이 늦어지지 않게 화면을 띄운 뒤에 시작한다
  unawaited(
    container
        .read(pushDeviceProvider)
        .start(
          onOpen: (data) => openNotification(container, container.read(appRouterProvider), data),
          onReceive: (title, data) => _receive(container, title, data),
        ),
  );
}

/// 앱을 보고 있을 때 온 푸시. iPhone은 배너가 뜨지만 안드로이드는 아무것도 뜨지 않아 화면 안에서 알린다.
void _receive(ProviderContainer container, String title, Map<String, dynamic> data) {
  container.invalidate(unreadCountProvider);
  container.invalidate(notificationsProvider);
  container.invalidate(hasUnreadChatProvider);
  if (data['path'] == '/friends') refreshFriends(container);
  refreshOpenEvent(container, data['path']);
  refreshOpenPromotion(container, data['path']);
  // 보고 있는 채팅방의 메시지는 화면에 이미 나온다
  if (data['path'] == '/chat/${container.read(viewingRoomProvider)}') return;
  final router = container.read(appRouterProvider);
  final context = router.routerDelegate.navigatorKey.currentContext;
  if (defaultTargetPlatform != TargetPlatform.android || title.isEmpty || context == null) return;
  showNotice(
    context,
    title,
    kind: NoticeKind.info,
    actionLabel: '보기',
    onAction: () => openNotification(container, router, data),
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
        theme: appTheme,
        routerConfig: router,
        builder: (context, child) => AnnotatedRegion(
          value: systemBarStyle,
          child: NoticeHost(
            child: SplashOverlay(
              child: GateZoom(
                child: AppGate(
                  onOpenAdmin: () => router.push(adminHome),
                  child: AdminCover(router: router, child: child!),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
