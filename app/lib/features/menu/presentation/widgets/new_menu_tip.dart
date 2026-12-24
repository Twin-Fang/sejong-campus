import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/settings/app_settings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/line_icon.dart';

const _closePath = 'M7 7l10 10M17 7L7 17';
const _arrow = 10.0;

/// 전체 메뉴 단추 아래에 새 기능이 나왔다고 한 번 알리는 말풍선. 메뉴를 보거나 닫으면 사라진다.
class NewMenuTip extends ConsumerStatefulWidget {
  const NewMenuTip({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<NewMenuTip> createState() => _NewMenuTipState();
}

class _NewMenuTipState extends ConsumerState<NewMenuTip> {
  final _link = LayerLink();
  final _portal = OverlayPortalController()..show();

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    return ListenableBuilder(
      listenable: settings,
      child: CompositedTransformTarget(link: _link, child: widget.child),
      builder: (context, child) => OverlayPortal(
        controller: _portal,
        overlayChildBuilder: (context) => settings.menuTip ? _bubble(context, settings) : const SizedBox.shrink(),
        child: child,
      ),
    );
  }

  Widget _bubble(BuildContext context, AppSettings settings) {
    final colors = context.colors;
    return Align(
      alignment: Alignment.topLeft,
      child: CompositedTransformFollower(
        link: _link,
        targetAnchor: Alignment.bottomRight,
        followerAnchor: Alignment.topRight,
        offset: const Offset(-AppSpace.s8, 0),
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Padding(
                padding: const EdgeInsets.only(right: AppSpace.s20),
                child: Transform.translate(
                  offset: const Offset(0, _arrow / 2),
                  child: Transform.rotate(
                    angle: .785398,
                    child: ColoredBox(
                      color: colors.fgNeutral,
                      child: const SizedBox.square(dimension: _arrow),
                    ),
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(color: colors.fgNeutral, borderRadius: BorderRadius.circular(AppRadius.r3)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => context.push('/menu'),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(AppSpace.s16, AppSpace.s12, 0, AppSpace.s12),
                        child: Text(
                          '새 기능이 나왔어요',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: colors.bgDefault, fontWeight: AppFont.semibold),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: '닫기',
                      onPressed: settings.closeMenuTip,
                      icon: LineIcon(_closePath, size: AppSpace.s16, color: colors.bgDefault),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
