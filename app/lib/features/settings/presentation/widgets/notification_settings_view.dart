import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../domain/entities/notification_settings.dart';
import '../providers/notification_settings_provider.dart';

/// 바꾼 것을 저장한다. 저장했으면 true, 못 했으면 까닭을 알리고 false다.
Future<bool> saveNotificationChange(BuildContext context, Future<void> change) async {
  try {
    await change;
    return true;
  } catch (error) {
    AppHaptics.error();
    if (context.mounted) showErrorNotice(context, errorMessageOf(error));
    return false;
  }
}

/// 알림 설정을 받아 그리는 화면.
class NotificationSettingsView extends ConsumerWidget {
  const NotificationSettingsView({super.key, required this.title, required this.builder});

  final String title;
  final List<Widget> Function(NotificationSettings settings) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(notificationSettingsProvider);
    final settings = async.isReloading ? null : async.value;
    return BackScaffold(
      title: title,
      body: settings != null
          ? ListView(
              padding: const EdgeInsets.only(bottom: AppSpace.s32),
              children: builder(settings),
            )
          : async.hasError && !async.isLoading
          ? MessageView.error(async.error!, onRetry: () => ref.invalidate(notificationSettingsProvider))
          : const Padding(
              padding: EdgeInsets.all(AppSpace.s20),
              child: Column(
                spacing: AppSpace.s16,
                children: [Skeleton(height: 40), Skeleton(height: 40), Skeleton(height: 40)],
              ),
            ),
    );
  }
}
