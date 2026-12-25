import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/empty_view.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../chat/presentation/pages/chat_list_page.dart' show chatIconPath;
import '../../../community/presentation/community_labels.dart';
import '../../../community/presentation/widgets/choice_sheet.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/friend.dart';
import '../../friend_providers.dart';
import '../friend_labels.dart';
import '../widgets/student_row.dart';

enum _Action { profile, chat, remove, block }

/// 친구와 받은 요청. 친구 알림을 누르면 여는 화면이다.
class FriendsPage extends ConsumerWidget {
  const FriendsPage({super.key});

  /// 바꾼 뒤에 목록을 다시 받는다. [done]은 되었을 때 알리는 글이다.
  Future<void> _change(BuildContext context, Future<void> Function() change, String done) async {
    final container = ProviderScope.containerOf(context);
    final changed = await attempt(context, change);
    // 이미 거둔 요청이면 실패한다. 그때도 목록을 맞춘다
    refreshFriends(container);
    if (changed && context.mounted) showNotice(context, done);
  }

  Future<void> _chat(BuildContext context, WidgetRef ref, Friend friend) async {
    String? roomId;
    await attempt(context, () async => roomId = await ref.read(friendRepositoryProvider).openChat(friend.memberId));
    if (roomId != null && context.mounted) await context.push('/chat/$roomId');
  }

  Future<void> _more(BuildContext context, WidgetRef ref, Friend friend) async {
    final action = await showChoiceSheet<_Action>(
      context,
      title: '${friend.name} 님',
      choices: const [
        (value: _Action.profile, label: '프로필 보기', detail: null),
        (value: _Action.chat, label: '대화하기', detail: null),
        (value: _Action.remove, label: '친구 끊기', detail: null),
        (value: _Action.block, label: '차단하기', detail: null),
      ],
    );
    if (action == null || !context.mounted) return;
    if (action == _Action.profile) {
      final container = ProviderScope.containerOf(context);
      await context.push('/members/${friend.memberId}');
      // 프로필에서도 친구를 끊을 수 있다
      refreshFriends(container);
      return;
    }
    if (action == _Action.chat) return _chat(context, ref, friend);
    final isBlock = action == _Action.block;
    final confirmed = await showConfirmDialog(
      context,
      title: isBlock ? '이 학생을 차단할까요?' : '친구를 끊을까요?',
      message: isBlock ? '친구가 끊기고 서로 찾을 수 없어요. 내 정보에서 언제든 풀 수 있어요.' : '지난 대화는 볼 수 있지만 새 메시지는 보낼 수 없어요. 상대에게는 알리지 않아요.',
      confirmLabel: isBlock ? '차단하기' : '친구 끊기',
    );
    if (!confirmed || !context.mounted) return;
    final repository = ref.read(friendRepositoryProvider);
    await _change(
      context,
      () => isBlock ? repository.block(friend.memberId) : repository.remove(friend.memberId),
      isBlock ? '차단했어요' : '친구를 끊었어요',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final friendsAsync = ref.watch(friendsProvider), requestsAsync = ref.watch(friendRequestsProvider);
    final friends = currentOf(friendsAsync), requests = currentOf(requestsAsync);
    final repository = ref.read(friendRepositoryProvider);
    final container = ProviderScope.containerOf(context);
    final Widget list;
    if (friends == null || requests == null) {
      final failed = [
        friendsAsync,
        requestsAsync,
      ].where((async) => async.hasError && !async.isLoading && !async.hasValue).firstOrNull;
      list = failed != null
          ? MessageView.error(failed.error!, title: '친구를 불러오지 못했어요', onRetry: () => refreshFriends(container))
          : const SkeletonList(row: SkeletonRow(leading: 48));
    } else if (friends.isEmpty && requests.received.isEmpty && requests.sent.isEmpty) {
      list = LayoutBuilder(
        builder: (_, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: EmptyView(
              icon: peoplePath,
              title: '첫 친구를 만나 보세요',
              message: 'QR을 보여 주거나 이름으로 찾으면 연락처를 몰라도 대화할 수 있어요.',
              actionLabel: '내 QR 보여 주기',
              onAction: () => context.push('/friends/qr'),
            ),
          ),
        ),
      );
    } else {
      list = RefreshIndicator(
        onRefresh: () async {
          refreshFriends(container);
          await ref.read(friendsProvider.future).then<void>((_) {}, onError: (_) {});
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: AppSpace.s32),
          children: [
            if (requests.received.isNotEmpty) ...[
              _Heading('받은 요청 ${requests.received.length}'),
              for (final one in requests.received)
                StudentRow(
                  avatar: one.avatar,
                  name: one.name,
                  about: one.about,
                  trailing: [
                    AppButton(
                      label: '거절하기',
                      neutral: true,
                      compact: true,
                      onPressed: () => _change(context, () => repository.remove(one.memberId), '요청을 거절했어요'),
                    ),
                    AppButton(
                      label: '받기',
                      compact: true,
                      onPressed: () =>
                          _change(context, () => repository.accept(one.memberId), '${one.name} 님과 친구가 됐어요'),
                    ),
                  ],
                ),
              const SizedBox(height: AppSpace.s12),
              const SectionGap(),
            ],
            _Heading('친구 ${friends.length}'),
            if (friends.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s8),
                child: Text('요청을 받으면 친구가 여기에 보여요.', style: Theme.of(context).textTheme.bodyMedium),
              ),
            for (final one in friends)
              StudentRow(
                avatar: one.avatar,
                name: one.name,
                about: one.about,
                onTap: () => _more(context, ref, one),
                trailing: [
                  IconButton(
                    tooltip: '${one.name} 님과 대화하기',
                    onPressed: () => _chat(context, ref, one),
                    icon: LineIcon(chatIconPath, color: context.colors.fgMuted),
                  ),
                ],
              ),
            if (requests.sent.isNotEmpty) ...[
              const SizedBox(height: AppSpace.s12),
              const SectionGap(),
              _Heading('보낸 요청 ${requests.sent.length}'),
              for (final one in requests.sent)
                StudentRow(
                  avatar: one.avatar,
                  name: one.name,
                  about: one.about,
                  trailing: [
                    AppButton(
                      label: '요청 거두기',
                      neutral: true,
                      compact: true,
                      onPressed: () => _change(context, () => repository.remove(one.memberId), '요청을 거뒀어요'),
                    ),
                  ],
                ),
            ],
          ],
        ),
      );
    }
    return BackScaffold(
      title: '친구',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s12, AppSpace.s8, AppSpace.s12, AppSpace.s16),
            child: Row(
              children: [
                for (final (icon, label, path) in const [
                  (searchPath, '친구 찾기', '/friends/find'),
                  (qrPath, '내 QR', '/friends/qr'),
                  (scanPath, 'QR 찍기', '/friends/scan'),
                ])
                  Expanded(
                    child: MergeSemantics(
                      child: InkWell(
                        onTap: () => context.push(path),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
                          child: Column(
                            spacing: AppSpace.s8,
                            children: [
                              LineIcon(icon),
                              Text(
                                label,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.labelSmall?.copyWith(fontWeight: AppFont.semibold),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SectionGap(),
          Expanded(child: list),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s24, AppSpace.s20, AppSpace.s4),
    child: Semantics(header: true, child: Text(text, style: Theme.of(context).textTheme.titleLarge)),
  );
}
