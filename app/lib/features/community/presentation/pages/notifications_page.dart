import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/appear.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../community_providers.dart';
import '../../domain/entities/community_notification.dart';
import '../community_labels.dart';
import '../providers/community_data_providers.dart';
import '../widgets/community_gate.dart';
import '../widgets/load_more_button.dart';
import '../widgets/pending_view.dart';

/// 알림함: 내 글의 댓글과 내 댓글의 답글. 누르면 그 글을 연다.
class CommunityNotificationsPage extends StatelessWidget {
  const CommunityNotificationsPage({super.key});

  @override
  Widget build(BuildContext context) => BackScaffold(
    title: '알림함',
    body: CommunityGate(builder: (_) => const CommunityNotifications()),
  );
}

/// 알림 목록. 알림함과 커뮤니티의 내 활동 탭이 함께 쓴다.
class CommunityNotifications extends ConsumerStatefulWidget {
  const CommunityNotifications({super.key});

  @override
  ConsumerState<CommunityNotifications> createState() => _NotificationsState();
}

class _NotificationsState extends ConsumerState<CommunityNotifications> {
  Future<void> _readAll() => attempt(context, () async {
    await ref.read(communityRepositoryProvider).readAllNotifications();
    if (mounted) await _refresh();
  });

  // 하단 메뉴의 점도 함께 바뀐다
  Future<void> _refresh() async {
    ref.invalidate(communityHeadProvider);
    await ref.read(notificationsProvider.notifier).refresh();
  }

  Future<void> _open(CommunityNotification notification) async {
    context.push('/community/${notification.postId}');
    if (notification.read) return;
    try {
      await ref.read(communityRepositoryProvider).readNotification(notification.id);
      if (mounted) await _refresh();
    } on AppException {
      // 읽음으로 바꾸지 못해도 글은 열린다. 점이 남아 있어 다시 누르면 된다
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(notificationsProvider);
    final found = async.value;
    if (found == null) {
      return PendingView(async: async, failed: '알림을 불러오지 못했어요', onRetry: () => ref.invalidate(notificationsProvider));
    }
    final items = found.items;
    if (items.isEmpty) return const MessageView(message: '내 글이나 댓글에 답이 달리면 여기에 모여요.');
    return Appear(
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpace.s20,
          0,
          AppSpace.s20,
          // 떠 있는 하단 메뉴에 가리지 않게 끝을 비운다
          AppSpace.s24 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          if (items.any((item) => !item.read))
            Align(
              alignment: Alignment.centerRight,
              child: AppLinkButton(label: '모두 읽기', onPressed: _readAll),
            ),
          for (final item in items) _Row(notification: item, onTap: () => _open(item)),
          if (found.hasMore)
            LoadMoreButton(label: '알림 더 보기', onLoad: ref.read(notificationsProvider.notifier).loadMore),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.notification, required this.onTap});

  final CommunityNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final what = notification.isReply ? '내 댓글에 답글을' : '내 글에 댓글을';
    return MergeSemantics(
      child: InkWell(
        onTap: onTap,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpace.s10,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpace.s8),
                    child: Semantics(
                      label: notification.read ? null : '읽지 않은 알림',
                      child: CircleAvatar(
                        radius: 4,
                        backgroundColor: notification.read ? Colors.transparent : colors.fgBrand,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpace.s4,
                      children: [
                        Text(
                          keepWords('${notification.author} 님이 $what 남겼어요'),
                          style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold),
                        ),
                        Text(
                          keepWords(notification.content),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.regular),
                        ),
                        Text(
                          '${notification.postTitle} · ${ago(notification.createdAt)}',
                          style: textTheme.bodyMedium?.copyWith(color: colors.fgSubtle),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
          ],
        ),
      ),
    );
  }
}
