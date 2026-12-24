import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_refresh_view.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../domain/entities/notification_item.dart';
import '../open_notification.dart';
import '../providers/notifications_provider.dart';
import '../widgets/notification_tile.dart';

/// 알림함.
class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({super.key});

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  Future<void> _refresh() async {
    try {
      ref.invalidate(unreadCountProvider);
      ref.invalidate(notificationsProvider);
      await ref.read(notificationsProvider.future);
    } catch (error) {
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
  }

  Future<void> _readAll() async {
    try {
      await markRead(ProviderScope.containerOf(context), null);
    } catch (error) {
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    }
  }

  // 열 화면이 있으면 그 화면을, 공지가 여럿이면 상세에서 그 목록을 보인다. 상세를 열면 읽음이 된다
  void _open(NotificationItem item) {
    if (item.path case final path?) {
      openNotificationPath(ProviderScope.containerOf(context), GoRouter.of(context), path);
      if (!item.read) markRead(ProviderScope.containerOf(context), item.id).ignore();
    } else if (item.noticeCount > 0) {
      context.push('/notifications/${item.id}');
    } else if (!item.read) {
      markRead(ProviderScope.containerOf(context), item.id).ignore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(notificationsProvider);
    final items = async.isReloading ? null : async.value;
    return BackScaffold(
      title: '알림',
      body: items != null
          ? _list(items)
          : async.hasError && !async.isLoading
          ? MessageView(
              message: errorMessageOf(async.error!),
              actionLabel: '다시 시도하기',
              onAction: () => ref.invalidate(notificationsProvider),
            )
          : const SkeletonList(row: SkeletonRow(lines: [.75, .5, .35])),
    );
  }

  Widget _list(List<NotificationItem> items) {
    final actions = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (items.any((item) => !item.read)) AppLinkButton(label: '모두 읽음', onPressed: _readAll),
          AppLinkButton(label: '알림 설정', onPressed: () => context.push('/settings/notifications')),
        ],
      ),
    );
    return AppRefreshView(
      onRefresh: _refresh,
      slivers: [
        SliverToBoxAdapter(child: actions),
        if (items.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: MessageView(message: '마감과 새 공지를 알려 드리면\n여기에 30일 동안 모여요.'),
          )
        else
          SliverList.separated(
            itemCount: items.length,
            separatorBuilder: (_, _) => const Divider(indent: 28, endIndent: 20),
            itemBuilder: (_, index) => NotificationTile(item: items[index], onTap: () => _open(items[index])),
          ),
      ],
    );
  }
}
