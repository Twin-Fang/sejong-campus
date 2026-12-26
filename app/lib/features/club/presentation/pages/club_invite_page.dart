import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/links/open_link.dart';
import '../../../../core/links/share_text.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/qr_code.dart';
import '../../club_providers.dart';
import '../../domain/entities/club.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_member_view.dart';
import '../widgets/club_parts.dart';

/// 로그인한 학생이 바로 부원이 되는 링크.
class ClubInvitePage extends ConsumerStatefulWidget {
  const ClubInvitePage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<ClubInvitePage> createState() => _ClubInvitePageState();
}

class _ClubInvitePageState extends ConsumerState<ClubInvitePage> with OneRequest {
  Future<void> _act(Future<void> Function() action, String done) async {
    if (!await send(action) || !mounted) return;
    showNotice(context, done);
    ref.invalidate(clubInviteProvider(widget.id));
  }

  Future<void> _create(String done) => _act(() => ref.read(clubOfficeRepositoryProvider).createInvite(widget.id), done);

  Future<void> _renew() async {
    final confirmed = await showConfirmDialog(
      context,
      title: '링크를 새로 만들까요?',
      message: '지금 링크로는 더 들어올 수 없어요. 새 링크를 다시 보내 주세요.',
      confirmLabel: '새로 만들기',
    );
    if (confirmed) await _create('새 링크를 만들었어요');
  }

  Future<void> _turnOff() async {
    final confirmed = await showConfirmDialog(
      context,
      title: '초대 링크를 끌까요?',
      message: '지금 링크로는 더 들어올 수 없어요. 이미 들어온 부원은 그대로예요.',
      confirmLabel: '끄기',
    );
    if (confirmed) await _act(() => ref.read(clubOfficeRepositoryProvider).deleteInvite(widget.id), '초대 링크를 껐어요');
  }

  Future<void> _copy(String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (mounted) showNotice(context, '초대 링크를 복사했어요');
  }

  @override
  Widget build(BuildContext context) =>
      ClubMemberView(title: '초대 링크', what: '초대 링크를', provider: clubInviteProvider(widget.id), builder: _content);

  List<Widget> _content(({String? path}) invite, MyClubs mine) {
    final url = invite.path == null ? null : webUrl(invite.path!);
    return [
      const ClubNote('링크를 연 학생은 로그인하고 바로 부원이 돼요. 함께할 사람에게만 보내 주세요.'),
      const SizedBox(height: AppSpace.s20),
      if (url == null)
        AppButton(label: '초대 링크 켜기', onPressed: isBusy ? null : () => _create('초대 링크를 켰어요'))
      else ...[
        Center(child: QrCode(url, label: '동아리 초대 QR')),
        const SizedBox(height: AppSpace.s16),
        SelectableText(url, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: AppSpace.s16),
        AppButton(label: '링크 복사하기', onPressed: () => _copy(url)),
        const SizedBox(height: AppSpace.s8),
        AppButton(label: '공유하기', neutral: true, onPressed: () => shareText(url)),
        ClubButtons([('새로 만들기', isBusy ? null : _renew), ('끄기', isBusy ? null : _turnOff)]),
      ],
    ];
  }
}
