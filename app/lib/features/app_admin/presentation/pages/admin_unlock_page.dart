import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../providers/admin_providers.dart';
import '../widgets/admin_parts.dart';

/// 하루에 세 번 틀려 막힌 학생이 오늘 다시 로그인할 수 있게 한다.
class AdminUnlockPage extends ConsumerStatefulWidget {
  const AdminUnlockPage({super.key});

  @override
  ConsumerState<AdminUnlockPage> createState() => _AdminUnlockPageState();
}

class _AdminUnlockPageState extends ConsumerState<AdminUnlockPage> with AdminAction {
  final _studentId = TextEditingController();
  String? _result;

  @override
  void dispose() {
    _studentId.dispose();
    super.dispose();
  }

  Future<void> _unlock() async {
    final id = _studentId.text.trim();
    final confirmed = await showConfirmDialog(
      context,
      title: '$id 계정의 로그인 제한을 풀까요?',
      message: '학생이 학교 포털에서 비밀번호를 확인했는지 먼저 물어봐 주세요. 풀면 오늘 3번 더 시도할 수 있어요.',
      confirmLabel: '제한 풀기',
    );
    if (!confirmed || !mounted) return;
    await run(() async {
      final unlocked = await ref.read(adminRepositoryProvider).unlockLogin(id);
      if (!mounted) return;
      _result = unlocked ? '$id 계정의 오늘 틀린 기록을 지웠어요. 이제 다시 로그인할 수 있어요.' : '$id 계정은 오늘 틀린 기록이 없어요. 학번이나 교번을 다시 확인해 주세요.';
    });
  }

  @override
  Widget build(BuildContext context) => AdminScaffold(
    title: '로그인 제한 풀기',
    footer: [AppButton(label: '제한 풀기', onPressed: isBusy || _studentId.text.trim().isEmpty ? null : _unlock)],
    children: [
      const AdminNote('하루에 3번 틀려 막힌 학생이 오늘 다시 로그인할 수 있게 해요.'),
      Padding(
        padding: const EdgeInsets.all(AppSpace.s20),
        child: AppTextField(
          label: '학번이나 교번',
          hint: '학생이 알려 준 번호',
          controller: _studentId,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          maxLength: 20,
          onChanged: (_) => setState(() => _result = null),
        ),
      ),
      if (_result case final result?) Semantics(liveRegion: true, child: AdminNote(result, isStrong: true)),
    ],
  );
}
