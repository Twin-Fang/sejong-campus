import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'back_button.dart';
import 'edge_swipe_back.dart';

/// 뒤로 가기 머리줄이 있는 화면(상세, 로그인). 지나온 화면이 없으면 홈으로 간다.
/// [onBack]을 주면 머리줄과 기기의 뒤로 가기가 모두 그 일을 한다.
class BackScaffold extends StatelessWidget {
  const BackScaffold({
    super.key,
    required this.body,
    this.face,
    this.title,
    this.subtitle,
    this.onBack,
    this.actions,
    this.overPicture = false,
  });

  final Widget body;

  /// 제목 왼쪽에 놓는 그림.
  final Widget? face;
  final String? title;

  /// 제목 아래의 작은 글.
  final String? subtitle;
  final VoidCallback? onBack;

  /// 머리줄 오른쪽에 놓는 버튼.
  final List<Widget>? actions;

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
      child: EdgeSwipeBack(
        enabled: onBack != null,
        child: Scaffold(
          extendBodyBehindAppBar: overPicture,
          appBar: AppBar(
            backgroundColor: overPicture ? Colors.transparent : null,
            // 투명한 머리줄은 어두운 바탕으로 보고 흰 아이콘을 그려, 어두운 아이콘으로 정해 준다
            systemOverlayStyle: overPicture ? systemBarStyle : null,
            leading: AppBackButton(onPressed: back),
            titleSpacing: 0,
            title: title == null
                ? null
                : face == null
                ? _title(context)
                : Row(
                    children: [
                      face!,
                      Flexible(child: _title(context)),
                    ],
                  ),
            actions: actions,
          ),
          body: overPicture ? body : SafeArea(top: false, child: body),
        ),
      ),
    );
  }

  Widget _title(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final subtitle = this.subtitle;
    if (subtitle == null) return Text(title!, style: textTheme.headlineSmall);
    // 머리줄의 높이가 정해져 있어 더 키우면 두 줄이 잘린다
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleLarge?.copyWith(height: 1.25),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.labelSmall?.copyWith(color: context.colors.fgMuted),
          ),
        ],
      ),
    );
  }
}
