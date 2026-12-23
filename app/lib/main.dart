import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'router/app_router.dart';

// 화면마다 다시 시도 버튼이 있어서 Riverpod의 자동 재시도는 끈다
void main() => runApp(ProviderScope(retry: (_, _) => null, child: const SejongCampusApp()));

class SejongCampusApp extends StatelessWidget {
  const SejongCampusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: '세종캠퍼스',
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      routerConfig: appRouter,
    );
  }
}
