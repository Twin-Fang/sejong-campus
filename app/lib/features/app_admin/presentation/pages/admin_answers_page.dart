import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../domain/entities/admin.dart';
import '../providers/admin_providers.dart';
import '../widgets/admin_parts.dart';

// 서버(SettingDefinition.CHAT_DAILY_ANSWERS)의 한도와 같다
const _max = 1000000;
const _title = 'AI 하루 답변 수';

/// 모든 학생의 답변을 더한 하루 한도를 늘리거나 줄인다.
class AdminAnswersPage extends ConsumerStatefulWidget {
  const AdminAnswersPage({super.key});

  @override
  ConsumerState<AdminAnswersPage> createState() => _AdminAnswersPageState();
}

class _AdminAnswersPageState extends ConsumerState<AdminAnswersPage> with AdminAction {
  final _count = TextEditingController();

  @override
  void dispose() {
    _count.dispose();
    super.dispose();
  }

  Future<void> _save(int next, AdminSettings settings) async {
    final used = settings.answeredToday;
    final confirmed = await showConfirmDialog(
      context,
      title: '하루 답변 수를 ${commaText(next)}번으로 바꿀까요?',
      message: next <= used
          ? '오늘 이미 ${commaText(used)}번 답했어요. 모든 학생이 자정까지 AI 답변을 받을 수 없고, 관련 공지 목록만 볼 수 있어요.'
          : '모든 학생의 답변을 더해 하루 ${commaText(next)}번까지 답해요.',
      confirmLabel: '바꾸기',
    );
    if (!confirmed || !mounted) return;
    final container = ProviderScope.containerOf(context);
    final saved = await run(() => ref.read(adminRepositoryProvider).saveSettings({AdminKey.dailyAnswers: '$next'}));
    refreshAdminSettings(container);
    if (!saved || !mounted) return;
    showNotice(context, '하루 답변 수를 바꿨어요');
    context.pop();
  }

  @override
  Widget build(BuildContext context) => AdminLoader(
    title: _title,
    value: ref.watch(adminSettingsProvider),
    onRetry: () => ref.invalidate(adminSettingsProvider),
    builder: (settings) {
      final current = int.parse(settings[AdminKey.dailyAnswers]), used = settings.answeredToday;
      final next = int.tryParse(_count.text), isReady = next != null && next <= _max && next != current;
      return AdminScaffold(
        title: _title,
        footer: [
          if (next != null && next > _max) EffectNote('${commaText(_max)}번까지 정할 수 있어요.'),
          if (isReady) ...[
            if (next <= used) const EffectNote('자정까지 관련 공지 목록만 보여 줘요.', lead: '바꾸면 오늘은 AI가 더 답하지 않아요.'),
            if (next > current) const EffectNote('답변이 늘면 AI 비용도 늘어요.'),
            if (next > used && next < current) EffectNote('오늘은 앞으로 ${commaText(next - used)}번 더 답해요.', isSafe: true),
          ],
          AppButton(label: '답변 수 바꾸기', onPressed: isBusy || !isReady ? null : () => _save(next, settings)),
        ],
        children: [
          AdminFacts([
            (label: '지금 하루 답변 수', value: '${commaText(current)}번', note: ''),
            (label: '오늘 답한 수', value: '${commaText(used)}번', note: ''),
          ]),
          Padding(
            padding: const EdgeInsets.all(AppSpace.s20),
            child: AppTextField(
              label: '바꿀 답변 수',
              hint: '모든 학생의 답변을 더한 수',
              controller: _count,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              maxLength: 7,
              onChanged: (_) => setState(() {}),
            ),
          ),
        ],
      );
    },
  );
}
