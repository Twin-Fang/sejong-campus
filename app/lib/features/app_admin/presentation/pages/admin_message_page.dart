import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../domain/entities/admin.dart';
import '../providers/admin_providers.dart';
import '../widgets/admin_parts.dart';

const _maxLength = 100;

/// 업데이트 화면이나 점검 화면에 보이는 글을 고친다. [settingKey]는 고칠 설정이다.
class AdminMessagePage extends ConsumerStatefulWidget {
  const AdminMessagePage({super.key, required this.title, required this.label, required this.settingKey});

  final String title;
  final String label;
  final String settingKey;

  @override
  ConsumerState<AdminMessagePage> createState() => _AdminMessagePageState();
}

class _AdminMessagePageState extends ConsumerState<AdminMessagePage> with AdminAction {
  final _message = TextEditingController();
  bool _isFilled = false;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final container = ProviderScope.containerOf(context);
    final saved = await run(
      () => ref.read(adminRepositoryProvider).saveSettings({widget.settingKey: _message.text.trim()}),
    );
    refreshAdminSettings(container);
    if (!saved || !mounted) return;
    showNotice(context, '안내 글을 바꿨어요');
    context.pop();
  }

  @override
  Widget build(BuildContext context) => AdminLoader(
    title: widget.title,
    value: ref.watch(adminSettingsProvider),
    onRetry: () => ref.invalidate(adminSettingsProvider),
    builder: (settings) {
      final current = settings[widget.settingKey];
      if (!_isFilled) {
        _isFilled = true;
        _message.text = current;
      }
      final next = _message.text.trim();
      return AdminScaffold(
        title: widget.title,
        footer: [
          if (settings.isMaintaining && widget.settingKey == AdminKey.maintenanceMessage)
            const EffectNote('점검 중이라 저장하면 바로 보여요.'),
          AppButton(label: '저장하기', onPressed: isBusy || next.isEmpty || next == current ? null : _save),
        ],
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpace.s20),
            child: AppTextField(
              label: widget.label,
              controller: _message,
              maxLength: _maxLength,
              minLines: 4,
              maxLines: 8,
              onChanged: (_) => setState(() {}),
            ),
          ),
        ],
      );
    },
  );
}
