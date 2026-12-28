import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../links/open_link.dart';
import '../links/share_text.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'back_button.dart';
import 'edge_swipe_back.dart';
import 'leave_guard.dart';
import 'line_icon.dart';

/// 뒤로 가기 머리줄이 있는 화면(상세, 로그인). 지나온 화면이 없으면 홈으로 간다. 링크로 주고받는 화면이면 공유 버튼이 붙는다.
/// [onBack]을 주면 머리줄과 기기의 뒤로 가기가 모두 그 일을 한다. 내용에 [LeaveGuard]가 있으면 그 전에 묻는다.
class BackScaffold extends StatefulWidget {
  const BackScaffold({
    super.key,
    required this.body,
    this.face,
    this.title,
    this.subtitle,
    this.onBack,
    this.actions,
    this.overPicture = false,
    this.closes = false,
    this.canShare = true,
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

  /// 글쓰기처럼 덮어서 여는 화면이라 뒤로 가기를 닫기(X) 모양으로 그린다.
  final bool closes;

  /// 화면에 보내는 단추가 따로 있으면 거짓이고, 링크로 주고받는 화면이어도 공유 버튼을 붙이지 않는다.
  final bool canShare;

  @override
  State<BackScaffold> createState() => BackScaffoldState();
}

class BackScaffoldState extends State<BackScaffold> {
  bool Function()? _isChanged;

  void addGuard(bool Function() isChanged) => _setGuard(() => _isChanged = isChanged);

  void removeGuard(bool Function() isChanged) => _setGuard(() {
    if (_isChanged == isChanged) _isChanged = null;
  });

  // 내용이 그려지거나 사라지는 도중에 불려, 다 그린 뒤에 바꾼다
  void _setGuard(VoidCallback change) => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) setState(change);
  });

  Future<void> _back() async {
    if ((_isChanged?.call() ?? false) && !await askToLeave(context)) return;
    if (!mounted) return;
    if (widget.onBack case final onBack?) return onBack();
    final navigator = Navigator.of(context);
    navigator.canPop() ? navigator.pop() : context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final BackScaffold(:body, :title, :subtitle, :actions, :overPicture) = widget;
    // 사진 보기처럼 주소가 없는 화면에서는 주소를 읽지 않는다
    final url = widget.canShare && ModalRoute.of(context)?.settings is Page
        ? shareUrl(GoRouterState.of(context).uri)
        : null;
    return PopScope(
      canPop: widget.onBack == null && Navigator.canPop(context),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: EdgeSwipeBack(
        enabled: widget.onBack != null || _isChanged != null,
        child: Scaffold(
          extendBodyBehindAppBar: overPicture,
          appBar: AppBar(
            backgroundColor: overPicture ? Colors.transparent : null,
            // 투명한 머리줄은 어두운 바탕으로 보고 흰 아이콘을 그려, 어두운 아이콘으로 정해 준다
            systemOverlayStyle: overPicture ? systemBarStyle : null,
            leading: AppBackButton(onPressed: _back, closes: widget.closes),
            titleSpacing: 0,
            title: title == null
                ? null
                : widget.face == null
                ? _title(context, title, subtitle)
                : Row(
                    children: [
                      widget.face!,
                      Flexible(child: _title(context, title, subtitle)),
                    ],
                  ),
            actions: [
              if (url != null)
                IconButton(
                  tooltip: '공유하기',
                  onPressed: () => shareText(url),
                  icon: const LineIcon('M12 15V4M7.5 8.5 12 4l4.5 4.5M7 11H5.5v9h13v-9H17'),
                ),
              ...?actions,
            ],
          ),
          body: overPicture ? body : SafeArea(top: false, child: body),
        ),
      ),
    );
  }

  Widget _title(BuildContext context, String title, String? subtitle) {
    final textTheme = Theme.of(context).textTheme;
    if (subtitle == null) return Text(title, style: textTheme.headlineSmall);
    // 머리줄의 높이가 정해져 있어 더 키우면 두 줄이 잘린다
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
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
