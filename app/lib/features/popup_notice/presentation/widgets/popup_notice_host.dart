import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/links/open_link.dart';
import '../../../../core/settings/app_settings.dart';
import '../../../app_status/presentation/providers/app_block_provider.dart';
import '../../../intro/presentation/widgets/gate_zoom.dart';
import '../providers/popup_notices_provider.dart';
import 'popup_notice_dialog.dart';

/// 홈이 보일 때 공지를 하나씩 띄운다. 첫 소개에서 넘어오는 중이거나 점검, 업데이트 화면이 있으면 끝난 뒤에 띄운다.
class PopupNoticeHost extends ConsumerStatefulWidget {
  const PopupNoticeHost({super.key, required this.atHome, required this.child});

  final bool atHome;
  final Widget child;

  @override
  ConsumerState<PopupNoticeHost> createState() => _PopupNoticeHostState();
}

class _PopupNoticeHostState extends ConsumerState<PopupNoticeHost> {
  bool _open = false;

  @override
  void initState() {
    super.initState();
    gateZoom.addListener(_onGateZoom);
  }

  @override
  void dispose() {
    gateZoom.removeListener(_onGateZoom);
    super.dispose();
  }

  void _onGateZoom() => setState(() {});

  Future<void> _show() async {
    if (!mounted || _open) return;
    _open = true;
    final notice = ref.read(popupNoticesProvider.notifier).take();
    final choice = await showPopupNotice(context, notice);
    if (!mounted) return;
    setState(() => _open = false);
    switch (choice) {
      case PopupChoice.hide:
        await ref.read(appSettingsProvider).hidePopup(notice.id);
      case PopupChoice.detail:
        await openLink(context, notice.url!);
      case null:
    }
  }

  @override
  Widget build(BuildContext context) {
    final block = ref.watch(appBlockProvider);
    final hasNotice = ref.watch(popupNoticesProvider).value?.isNotEmpty ?? false;
    final isClear = !block.isLoading && block.value == null && gateZoom.value == null;
    // 다른 화면이나 앞 공지가 위에 있으면 닫힌 뒤에 다시 그려져 이어서 띄운다
    if (widget.atHome && ModalRoute.isCurrentOf(context)! && isClear && hasNotice && !_open) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _show());
    }
    return widget.child;
  }
}
