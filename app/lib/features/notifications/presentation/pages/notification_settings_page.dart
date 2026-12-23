import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/push/push_device.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_snack_bar.dart';
import '../../domain/entities/notification_settings.dart';
import '../providers/notification_settings_provider.dart';
import '../widgets/keyword_editor.dart';

const _keywordCode = 'KEYWORD';

/// 알림 설정: 전체, 종류별, 관심 분야, 키워드.
class NotificationSettingsPage extends ConsumerStatefulWidget {
  const NotificationSettingsPage({super.key});

  @override
  ConsumerState<NotificationSettingsPage> createState() => _NotificationSettingsPageState();
}

class _NotificationSettingsPageState extends ConsumerState<NotificationSettingsPage> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // 기기 설정에서 알림을 허용하고 돌아왔을 수 있다
    _lifecycle = AppLifecycleListener(onResume: () => ref.invalidate(pushBlockedProvider));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<bool> _change(NotificationSettingsChange change) async {
    try {
      await ref.read(notificationSettingsProvider.notifier).change(change);
      return true;
    } catch (error) {
      if (mounted) showNotice(context, errorMessageOf(error));
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(notificationSettingsProvider);
    final settings = async.isReloading ? null : async.value;
    return BackScaffold(
      title: '알림 설정',
      body: settings != null
          ? _content(settings)
          : async.hasError && !async.isLoading
          ? MessageView(
              message: errorMessageOf(async.error!),
              actionLabel: '다시 시도하기',
              onAction: () => ref.invalidate(notificationSettingsProvider),
            )
          : const Center(child: CircularProgressIndicator()),
    );
  }

  Widget _content(NotificationSettings settings) {
    final on = settings.enabled;
    final groups = {for (final option in settings.options) option.group};
    final keywordsOn = on && settings.options.any((option) => option.code == _keywordCode && option.enabled);
    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        if (ref.watch(pushBlockedProvider).value ?? false) const _BlockedNote(),
        _SwitchRow(
          label: '전체 알림',
          strong: true,
          value: on,
          onChanged: (value) => _change(NotificationSettingsChange(enabled: value)),
        ),
        for (final group in groups) ...[
          _GroupTitle(group),
          for (final option in settings.options)
            if (option.group == group) ...[
              _SwitchRow(
                label: option.label,
                value: option.enabled,
                onChanged: on ? (value) => _change(NotificationSettingsChange(options: {option.code: value})) : null,
              ),
              if (option.code == _keywordCode)
                KeywordEditor(
                  keywords: settings.keywords,
                  enabled: keywordsOn,
                  onChanged: (keywords) => _change(NotificationSettingsChange(keywords: keywords)),
                ),
            ],
        ],
        const _GroupTitle('관심 분야 새 공지', note: '하루 한 번, 저녁 6시쯤 모아서 알려 드려요'),
        for (final interest in settings.interests)
          _SwitchRow(
            label: interest.label,
            value: interest.enabled,
            onChanged: on ? (value) => _change(NotificationSettingsChange(interests: {interest.code: value})) : null,
          ),
      ],
    );
  }
}

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.title, {this.note});

  final String title;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final note = this.note;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Container(height: 8, color: context.colors.bgNeutralWeak),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(header: true, child: Text(title, style: textTheme.titleLarge)),
              if (note != null) Text(note, style: textTheme.bodyMedium),
            ],
          ),
        ),
      ],
    );
  }
}

/// [onChanged]가 null이면 전체 알림이 꺼진 것이다. 켜 둔 값은 그대로 보인다.
class _SwitchRow extends StatelessWidget {
  const _SwitchRow({required this.label, required this.value, required this.onChanged, this.strong = false});

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SwitchListTile.adaptive(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      title: Text(
        label,
        style: (strong ? textTheme.titleLarge : textTheme.bodyLarge)?.copyWith(
          color: onChanged == null ? context.colors.fgSubtle : null,
        ),
      ),
      activeTrackColor: context.colors.fgBrand,
      value: value,
      onChanged: onChanged,
    );
  }
}

class _BlockedNote extends StatelessWidget {
  const _BlockedNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: context.colors.bgBrandWeak, borderRadius: BorderRadius.circular(12)),
      child: Text('기기 설정에서 세종캠퍼스의 알림을 허용하면 받을 수 있어요.', style: Theme.of(context).textTheme.bodyLarge),
    );
  }
}
