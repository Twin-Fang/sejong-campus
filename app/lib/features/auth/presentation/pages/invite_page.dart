import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/format.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../../../../router/locations.dart';
import '../providers/invite_code_provider.dart';

/// 친구가 보낸 초대 링크를 연 화면. 가입할 때 코드를 다시 적지 않게 들고 간다.
class InvitePage extends ConsumerWidget {
  const InvitePage({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(sessionTokenProvider) != null) {
      return BackScaffold(
        body: MessageView(
          scene: SolidScene.lost,
          title: '이미 가입했어요',
          message: '초대 코드는 처음 가입할 때만 쓸 수 있어요.',
          actionLabel: '나도 친구 초대하기',
          onAction: () => context.pushReplacement('/credit/invite'),
        ),
      );
    }
    ref.listen(inviteCheckProvider(code), (_, next) {
      if (next.value?.valid ?? false) ref.read(inviteCodeProvider.notifier).keep(code);
    });
    final async = ref.watch(inviteCheckProvider(code));
    final found = async.value;
    void join() => context.pushReplacement(loginLocation());
    return BackScaffold(
      body: async.hasError && !async.isLoading
          ? MessageView.error(async.error!, onRetry: () => ref.invalidate(inviteCheckProvider(code)))
          : found == null
          ? const SizedBox.shrink()
          : found.valid
          ? MessageView(
              title: '친구가 세종캠퍼스에 초대했어요',
              message: found.amount > 0
                  ? '처음 가입하면 ${commaText(found.amount)}크레딧을 바로 받아요.'
                  : '공지부터 수업, 동아리, 장터까지 한곳에서 봐요.',
              actionLabel: '가입하기',
              onAction: join,
            )
          : MessageView(
              scene: SolidScene.lost,
              title: '초대 코드가 달라요',
              message: '친구에게 링크를 다시 받아 주세요.',
              actionLabel: '초대 없이 가입하기',
              onAction: join,
            ),
    );
  }
}
