import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'back_button.dart';

/// 뒤로 가기 머리줄이 있는 화면(상세, 로그인). 지나온 화면이 없으면 홈으로 간다.
/// [onBack]을 주면 머리줄과 기기의 뒤로 가기가 모두 그 일을 한다.
class BackScaffold extends StatelessWidget {
  const BackScaffold({super.key, required this.body, this.title, this.onBack, this.overPicture = false});

  final Widget body;
  final String? title;
  final VoidCallback? onBack;

  /// 내용이 화면을 가득 채우는 그림이라 머리줄이 그 위에 떠 있다. 안전 영역은 내용이 챙긴다.
  final bool overPicture;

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
        extendBodyBehindAppBar: overPicture,
        appBar: AppBar(
          backgroundColor: overPicture ? Colors.transparent : null,
          leading: AppBackButton(onPressed: back),
          titleSpacing: 0,
          title: title == null ? null : Text(title!, style: Theme.of(context).textTheme.headlineSmall),
        ),
        body: overPicture ? body : SafeArea(top: false, child: body),
      ),
    );
  }
}
