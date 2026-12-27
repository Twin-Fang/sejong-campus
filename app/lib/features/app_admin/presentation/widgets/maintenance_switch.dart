import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../domain/entities/admin.dart';
import '../providers/admin_providers.dart';
import 'admin_parts.dart';

/// 점검을 끄는 버튼. 관리의 첫 화면과 점검 화면이 같이 쓴다. 끄는 동안에는 onPressed가 null이다.
class MaintenanceOffButton extends ConsumerStatefulWidget {
  const MaintenanceOffButton({super.key, required this.builder});

  final Widget Function(VoidCallback? onPressed) builder;

  @override
  ConsumerState<MaintenanceOffButton> createState() => _MaintenanceOffButtonState();
}

class _MaintenanceOffButtonState extends ConsumerState<MaintenanceOffButton> with AdminAction {
  Future<void> _turnOff() async {
    final confirmed = await showConfirmDialog(
      context,
      title: '점검을 끌까요?',
      message: '모든 학생이 바로 앱을 다시 쓸 수 있어요. 고치던 일이 끝났는지 먼저 봐 주세요.',
      confirmLabel: '점검 끄기',
    );
    if (!confirmed || !mounted) return;
    final container = ProviderScope.containerOf(context);
    // 지난 예정 시각이 다음 점검에 남지 않게 함께 비운다
    final saved = await run(
      () =>
          ref.read(adminRepositoryProvider).saveSettings({AdminKey.maintenance: 'false', AdminKey.maintenanceEnd: ''}),
    );
    refreshAdminSettings(container);
    if (saved && mounted) showNotice(context, '점검을 껐어요');
  }

  @override
  Widget build(BuildContext context) => widget.builder(isBusy ? null : _turnOff);
}
