import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'line_icon.dart';

const _backPath = 'M19 12H5M11 6l-6 6 6 6';

/// 뒤로 가기 머리줄이 있는 화면(상세, 로그인). 지나온 화면이 없으면 홈으로 간다.
/// [onBack]을 주면 머리줄과 기기의 뒤로 가기가 모두 그 일을 한다.
class BackScaffold extends StatelessWidget {
  const BackScaffold({super.key, required this.body, this.title, this.onBack});

  final Widget body;
  final String? title;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final canPop = onBack == null && context.canPop();
    final back = onBack ?? () => context.canPop() ? context.pop() : context.go('/');
    return PopScope(
      canPop: canPop,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(tooltip: '뒤로', onPressed: back, icon: const LineIcon(_backPath)),
          title: title == null ? null : Text(title!, style: Theme.of(context).textTheme.titleLarge),
        ),
        body: SafeArea(top: false, child: body),
      ),
    );
  }
}
