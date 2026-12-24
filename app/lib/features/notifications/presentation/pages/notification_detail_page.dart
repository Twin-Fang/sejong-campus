import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../notice/presentation/widgets/notice_tile.dart';
import '../../domain/entities/notification_item.dart';
import '../providers/notifications_provider.dart';
import '../widgets/notification_tile.dart';

/// 묶음 알림 하나와 그 안의 공지.
class NotificationDetailPage extends ConsumerStatefulWidget {
  const NotificationDetailPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<NotificationDetailPage> createState() => _NotificationDetailPageState();
}

class _NotificationDetailPageState extends ConsumerState<NotificationDetailPage> {
  @override
  void initState() {
    super.initState();
    // 그리는 도중에는 다른 화면의 값을 바꿀 수 없다. 읽음으로 바꾸지 못해도 내용은 본다
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) markRead(ProviderScope.containerOf(context), widget.id).ignore();
    });
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(notificationDetailProvider(widget.id));
    final detail = async.isReloading ? null : async.value;
    return BackScaffold(
      title: '알림',
      body: detail != null
          ? _content(context, detail)
          : async.hasError && !async.isLoading
          ? MessageView(
              message: errorMessageOf(async.error!),
              actionLabel: '다시 시도하기',
              onAction: () => ref.invalidate(notificationDetailProvider(widget.id)),
            )
          : const SkeletonList(
              header: [
                SizedBox(height: AppSpace.s12),
                SkeletonLine(.6, height: 22),
                SizedBox(height: AppSpace.s10),
                SkeletonLine(.9),
                SizedBox(height: AppSpace.s10),
                SkeletonLine(.3),
                SizedBox(height: AppSpace.s12),
              ],
            ),
    );
  }

  Widget _content(BuildContext context, NotificationDetail detail) {
    final textTheme = Theme.of(context).textTheme;
    return ListView.separated(
      itemCount: detail.notices.length + 1,
      separatorBuilder: (_, _) => const Divider(indent: 20, endIndent: 20),
      itemBuilder: (_, index) => index > 0
          ? NoticeTile(notice: detail.notices[index - 1])
          : Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  Semantics(header: true, child: Text(detail.item.title, style: textTheme.titleLarge)),
                  Text(detail.item.body, style: textTheme.bodyMedium),
                  Text(receivedText(detail.item.createdAt), style: textTheme.bodyMedium),
                ],
              ),
            ),
    );
  }
}
