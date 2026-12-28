import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/links/open_link.dart';
import '../../../../core/links/share_text.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_motion.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/edge_swipe_back.dart';
import '../../../../core/widgets/leave_guard.dart';
import '../../../../core/widgets/line_icon.dart';
import '../market_look.dart';

const _backPath = 'M15 5l-7 7 7 7';
const _closePath = 'M6 6l12 12M18 6 6 18';
const _sharePath = 'M12 15V4M7.5 8.5 12 4l4.5 4.5M7 11H5.5v9h13v-9H17';

/// 장터의 글 보기와 글 쓰기의 틀. 지나온 화면이 없으면 장터로 간다.
class MarketScaffold extends StatelessWidget {
  const MarketScaffold({
    super.key,
    required this.body,
    this.title,
    this.isForm = false,
    this.hasPhoto = false,
    this.isOverPhoto = false,
    this.isChanged,
    this.action,
  });

  final Widget body;
  final String? title;

  /// 글 쓰는 화면이라 뒤로 대신 닫기가 있고 공유하기가 없다.
  final bool isForm;

  /// 사진이 맨 위부터 보이는 글이라 머리줄이 그 위에 떠 있다.
  final bool hasPhoto;

  /// 아직 사진 위에 있어 머리줄이 투명하고 그림이 희다.
  final bool isOverPhoto;

  /// 적은 것이 있으면 나가기 전에 묻는다.
  final bool Function()? isChanged;
  final Widget? action;

  Future<void> _leave(BuildContext context) async {
    if ((isChanged?.call() ?? false) && !await askToLeave(context)) return;
    if (!context.mounted) return;
    context.canPop() ? context.pop() : context.go('/market');
  }

  /// 밝은 사진에서도 머리줄의 흰 그림이 보이게 화면 위를 어둡게 한다.
  Widget _shaded(BuildContext context) => Stack(
    children: [
      Positioned.fill(child: body),
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        height: MarketSize.shade,
        child: IgnorePointer(
          child: AnimatedOpacity(
            opacity: isOverPhoto ? 1 : 0,
            duration: AppMotion.of(context, AppMotion.fast),
            child: const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x73000000), Color(0x00000000)],
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final url = isForm ? null : shareUrl(GoRouterState.of(context).uri);
    return PopScope(
      canPop: isChanged == null && context.canPop(),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave(context);
      },
      child: EdgeSwipeBack(
        enabled: isChanged != null,
        child: Scaffold(
          extendBodyBehindAppBar: hasPhoto,
          appBar: PreferredSize(
            preferredSize: const Size.fromHeight(MarketSize.bar),
            child: _FadingBar(
              isClear: isOverPhoto,
              builder: (background, tint) => AppBar(
                toolbarHeight: MarketSize.bar,
                backgroundColor: background,
                scrolledUnderElevation: 0,
                systemOverlayStyle: isOverPhoto
                    ? systemBarStyle.copyWith(
                        statusBarBrightness: Brightness.dark,
                        statusBarIconBrightness: Brightness.light,
                      )
                    : systemBarStyle,
                automaticallyImplyLeading: false,
                leading: tint(
                  IconButton(
                    tooltip: isForm ? '닫기' : '뒤로',
                    onPressed: () => _leave(context),
                    icon: LineIcon(isForm ? _closePath : _backPath, size: MarketSize.barIcon),
                  ),
                ),
                centerTitle: true,
                title: title == null ? null : Text(title!, style: MarketText.barTitle),
                actions: [
                  if (url != null)
                    tint(
                      IconButton(
                        constraints: const BoxConstraints.tightFor(width: MarketSize.touch, height: MarketSize.touch),
                        style: IconButton.styleFrom(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                        tooltip: '공유하기',
                        onPressed: () => shareText(url),
                        icon: const LineIcon(_sharePath),
                      ),
                    ),
                  if (action case final action?) isForm ? action : tint(action),
                  const SizedBox(width: AppSpace.s4),
                ],
              ),
            ),
          ),
          body: hasPhoto ? _shaded(context) : body,
        ),
      ),
    );
  }
}

/// 사진 위와 아래에서 바탕과 그림의 색이 스르르 바뀌는 머리줄.
class _FadingBar extends StatelessWidget {
  const _FadingBar({required this.isClear, required this.builder});

  final bool isClear;
  final Widget Function(Color background, Widget Function(Widget child) tint) builder;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: isClear ? 0 : 1),
      duration: AppMotion.of(context, AppMotion.fast),
      builder: (_, shown, _) => builder(
        colors.bgDefault.withValues(alpha: shown),
        (child) => ColorFiltered(
          colorFilter: ColorFilter.mode(Color.lerp(AppColors.onSolid, colors.fgNeutral, shown)!, BlendMode.srcIn),
          child: child,
        ),
      ),
    );
  }
}
