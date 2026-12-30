import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/format.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/links/open_link.dart';
import '../../../../core/links/share_text.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/qr_code.dart';
import '../../domain/entities/invite.dart';
import '../invite_labels.dart';
import '../providers/me_data_providers.dart';
import '../widgets/detail_layout.dart';

/// 친구 초대하기: 내 링크와 코드, 가입한 친구 수와 받은 크레딧. 누가 가입했는지는 보이지 않는다.
class MyInvitePage extends ConsumerWidget {
  const MyInvitePage({super.key});

  Future<void> _copy(BuildContext context, String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (context.mounted) showNotice(context, '초대 코드를 복사했어요');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(inviteProvider);
    final invite = currentOf(async);
    return BackScaffold(
      title: '친구 초대하기',
      body: invite == null
          ? DetailPending(async: async, onRetry: () => ref.invalidate(inviteProvider))
          : _content(context, invite),
    );
  }

  Widget _content(BuildContext context, Invite invite) {
    final textTheme = Theme.of(context).textTheme;
    final url = webUrl(invite.path);
    return DetailLayout(
      footer: [
        AppButton(label: '링크 공유하기', onPressed: () => shareText('세종캠퍼스에 초대할게요. 초대 코드: ${invite.code}\n$url')),
        const SizedBox(height: AppSpace.s8),
        AppButton(label: '코드 복사하기', neutral: true, onPressed: () => _copy(context, invite.code)),
      ],
      children: [
        Text(keepWords(inviteAbout(invite)), style: textTheme.titleLarge),
        const SizedBox(height: AppSpace.s20),
        BigNumbers([
          (label: '가입한 친구', value: '${commaText(invite.friends)}명'),
          (label: '받은 크레딧', value: commaText(invite.received)),
        ]),
        const SizedBox(height: AppSpace.s24),
        Center(child: QrCode(url, label: '친구가 찍을 초대 QR')),
        const SizedBox(height: AppSpace.s16),
        const MutedText('초대 코드', center: true),
        SelectableText(invite.code, textAlign: TextAlign.center, style: textTheme.headlineMedium),
        const SizedBox(height: AppSpace.s16),
        const MutedText('한 번이라도 가입했던 친구는 초대로 세지 않아요.', center: true),
      ],
    );
  }
}
