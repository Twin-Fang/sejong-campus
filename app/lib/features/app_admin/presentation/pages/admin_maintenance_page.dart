import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../app_status/domain/entities/app_status.dart';
import '../../../app_status/presentation/widgets/app_gate.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../domain/entities/admin.dart';
import '../providers/admin_providers.dart';
import '../widgets/admin_parts.dart';
import '../widgets/end_field.dart';
import '../widgets/maintenance_switch.dart';

/// 앱 점검을 켜고 끈다. 켜면 모든 학생이 앱을 쓰지 못해 먼저 묻는다.
class AdminMaintenancePage extends ConsumerStatefulWidget {
  const AdminMaintenancePage({super.key});

  @override
  ConsumerState<AdminMaintenancePage> createState() => _AdminMaintenancePageState();
}

class _AdminMaintenancePageState extends ConsumerState<AdminMaintenancePage> with AdminAction {
  Future<void> _turnOn(DateTime? end) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '앱 점검을 켤까요?',
      message:
          '모든 학생이 앱을 쓸 수 없어요. 앱을 열거나 돌아올 때 점검 화면이 보여요. 웹은 그대로 쓸 수 있어요.\n\n'
          '${end == null ? '끝나는 때는 알려 주지 않아요.' : '${longTime(end)}에 끝난다고 알려요.'}',
      confirmLabel: '점검 켜기',
    );
    if (!confirmed || !mounted) return;
    final container = ProviderScope.containerOf(context);
    final saved = await run(
      () => ref.read(adminRepositoryProvider).saveSettings({
        AdminKey.maintenance: 'true',
        if (end == null) AdminKey.maintenanceEnd: '',
      }),
    );
    refreshAdminSettings(container);
    if (saved && mounted) showNotice(context, '점검을 켰어요');
  }

  @override
  Widget build(BuildContext context) => AdminLoader(
    title: '앱 점검',
    value: ref.watch(adminSettingsProvider),
    onRetry: () => ref.invalidate(adminSettingsProvider),
    builder: (settings) {
      final isOn = settings.isMaintaining, changed = settings.values[AdminKey.maintenance]!;
      // 이미 지난 시각은 켤 때 알릴 것이 못 된다
      final planned = settings.maintenanceEnd;
      final end = !isOn && planned != null && !planned.isAfter(seoulNow()) ? null : planned;
      final by = changed.updatedBy, at = changed.updatedAt;
      return AdminScaffold(
        title: '앱 점검',
        footer: [
          if (isOn)
            MaintenanceOffButton(
              builder: (onPressed) => AppButton(label: '점검 끄기', onPressed: onPressed),
            )
          else
            AppButton(label: '점검 켜기', onPressed: isBusy ? null : () => _turnOn(end)),
        ],
        children: [
          if (isOn)
            StatusBox(
              label: '점검 중이에요',
              title: '모든 학생이 앱을 쓸 수 없어요',
              note: by == null || at == null ? null : '$by 님이 ${pastText(at)}에 켰어요',
              isAlarm: true,
            )
          else
            const StatusBox(label: '꺼져 있어요', title: '학생이 앱을 쓰고 있어요'),
          AppRow(
            label: '안내 글',
            description: settings[AdminKey.maintenanceMessage],
            onTap: () => context.push('/admin/maintenance/message'),
          ),
          AppRow(
            label: '끝나는 때',
            description: end == null ? '정하지 않았어요' : longTime(end),
            onTap: () => context.push('/admin/maintenance/end'),
          ),
          AppRow(label: '학생에게 보이는 화면', onTap: () => context.push('/admin/maintenance/preview')),
        ],
      );
    },
  );
}

/// 점검이 끝나는 예정 시각을 정한다.
class AdminMaintenanceEndPage extends ConsumerStatefulWidget {
  const AdminMaintenanceEndPage({super.key});

  @override
  ConsumerState<AdminMaintenanceEndPage> createState() => _AdminMaintenanceEndPageState();
}

class _AdminMaintenanceEndPageState extends ConsumerState<AdminMaintenanceEndPage> with AdminAction {
  EndChoice? _choice;
  DateTime? _picked;

  Future<void> _save(DateTime? end) async {
    final container = ProviderScope.containerOf(context);
    String two(int number) => '$number'.padLeft(2, '0');
    final value = end == null
        ? ''
        : '${end.year}-${two(end.month)}-${two(end.day)} ${two(end.hour)}:${two(end.minute)}';
    final saved = await run(() => ref.read(adminRepositoryProvider).saveSettings({AdminKey.maintenanceEnd: value}));
    refreshAdminSettings(container);
    if (!saved || !mounted) return;
    showNotice(context, '끝나는 때를 바꿨어요');
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final choice = _choice, end = choice?.endFrom(seoulNow(), _picked);
    final isReady = choice == EndChoice.none || end != null && end.isAfter(seoulNow());
    return AdminScaffold(
      title: '점검이 끝나는 때',
      footer: [
        if (end != null) EffectNote(isReady ? '${longTime(end)}에 끝난다고 알려요.' : '지금보다 뒤의 시각을 골라 주세요.', isSafe: isReady),
        AppButton(label: '저장하기', onPressed: isBusy || !isReady ? null : () => _save(end)),
      ],
      children: [
        const AdminNote('시간이 돼도 저절로 꺼지지 않아요. 끝나면 직접 꺼 주세요.'),
        EndField(
          options: const [EndChoice.halfHour, EndChoice.hour, EndChoice.twoHours, EndChoice.pick, EndChoice.none],
          choice: choice,
          picked: _picked,
          onChoose: (choice) => setState(() => _choice = choice),
          onPick: (picked) => setState(() => _picked = picked),
        ),
      ],
    );
  }
}

/// 점검을 켰을 때 학생에게 보이는 화면을 그대로 보인다.
class AdminMaintenancePreviewPage extends ConsumerWidget {
  const AdminMaintenancePreviewPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AdminLoader(
    title: '학생에게 보이는 화면',
    value: ref.watch(adminSettingsProvider),
    onRetry: () => ref.invalidate(adminSettingsProvider),
    builder: (settings) {
      final end = settings.maintenanceEnd;
      return BackScaffold(
        title: '학생에게 보이는 화면',
        body: Padding(
          padding: const EdgeInsets.all(AppSpace.s20),
          child: MaintenanceView(
            Maintenance(
              message: settings[AdminKey.maintenanceMessage],
              endsAt: end == null
                  ? null
                  : DateTime.utc(end.year, end.month, end.day, end.hour, end.minute).subtract(const Duration(hours: 9)),
            ),
          ),
        ),
      );
    },
  );
}
