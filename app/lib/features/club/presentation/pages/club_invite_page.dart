import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/links/open_link.dart';
import '../../../../core/links/share_text.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_row.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/qr_code.dart';
import '../../club_providers.dart';
import '../../domain/entities/club.dart';
import '../../domain/entities/club_office.dart';
import '../club_labels.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_member_view.dart';
import '../widgets/club_parts.dart';
import '../widgets/join_requests.dart';

const _linkEnds = '지금 링크로는 더 신청할 수 없어요. 이미 들어온 신청은 그대로 있어요.';

/// 가입 신청을 받는 링크.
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
      message: _linkEnds,
      confirmLabel: '새로 만들기',
    );
    if (confirmed) await _create('새 링크를 만들었어요');
  }

  Future<void> _drop() async {
    final confirmed = await showConfirmDialog(context, title: '초대 링크를 지울까요?', message: _linkEnds, confirmLabel: '지우기');
    if (confirmed) await _act(() => ref.read(clubOfficeRepositoryProvider).deleteInvite(widget.id), '초대 링크를 지웠어요');
  }

  Future<void> _change(bool accepting) => _act(
    () => ref.read(clubOfficeRepositoryProvider).changeAccepting(widget.id, accepting: accepting),
    accepting ? '가입 신청을 받고 있어요' : '가입 신청을 그만 받아요',
  );

  Future<void> _copy(String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (mounted) showNotice(context, '초대 링크를 복사했어요');
  }

  @override
  Widget build(BuildContext context) =>
      ClubMemberView(title: '초대 링크', what: '초대 링크를', provider: clubInviteProvider(widget.id), builder: _content);

  List<Widget> _content(({ClubInvite invite, int joins}) found, MyClubs mine) {
    final (:invite, :joins) = found;
    final isStaff = mine.gradeIn(widget.id) == ClubGrade.staff;
    final url = invite.path == null ? null : webUrl(invite.path!);
    return [
      const ClubNote('링크를 연 학생이 가입을 신청하면 회장과 부회장이 승인해요.'),
      const ClubNote('승인하기 전에는 공지, 행사, 채팅방, 명부가 보이지 않아요.'),
      const SizedBox(height: AppSpace.s20),
      if (url == null)
        if (isStaff)
          const ClubNote('회장과 부회장이 초대 링크를 만들면 여기에 보여요.')
        else
          AppButton(label: '초대 링크 만들기', onPressed: isBusy ? null : () => _create('초대 링크를 만들었어요'))
      else ...[
        if (isStaff)
          AppRow(
            label: invite.isAccepting ? '가입 신청을 받고 있어요' : '지금은 가입 신청을 받지 않아요',
            description: '${acceptingAbout(invite, isStaff: true)}\n회장과 부회장이 바꿀 수 있어요.',
            padding: EdgeInsets.zero,
          )
        else
          AppSwitchRow(
            label: '가입 신청 받기',
            description: acceptingAbout(invite),
            padding: EdgeInsets.zero,
            value: invite.isAccepting,
            onChanged: isBusy ? null : _change,
          ),
        const SizedBox(height: AppSpace.s20),
        Center(child: QrCode(url, label: '동아리 초대 QR')),
        const SizedBox(height: AppSpace.s16),
        SelectableText(url, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
        const SizedBox(height: AppSpace.s16),
        AppButton(label: '링크 복사하기', onPressed: () => _copy(url)),
        const SizedBox(height: AppSpace.s8),
        AppButton(label: '공유하기', neutral: true, onPressed: () => shareText(url)),
        if (!isStaff) ClubButtons([('새로 만들기', isBusy ? null : _renew), ('링크 지우기', isBusy ? null : _drop)]),
      ],
      if (joins > 0) ...[
        const SizedBox(height: AppSpace.s20),
        JoinRequestsRow(
          count: joins,
          grade: mine.gradeIn(widget.id),
          onTap: () => context.push('/clubs/${widget.id}/manage/roster'),
        ),
      ],
    ];
  }
}
