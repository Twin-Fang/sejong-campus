import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../club_providers.dart';
import '../../domain/entities/club_activity.dart';
import '../club_labels.dart';
import '../providers/club_data_providers.dart';
import 'club_logo.dart';
import 'club_member_view.dart';
import 'club_parts.dart';

const myClubsPath = '/clubs/mine';
const _closed = '지금은 가입 신청을 받지 않아요';

typedef _Action = ({String label, VoidCallback? onPressed, bool neutral});

/// 초대받은 동아리에 가입을 신청하고 결과를 본다. QR을 찍은 뒤의 판과, 링크나 알림으로 연 화면이 함께 쓴다.
/// 링크의 [code]와 결과 알림의 [clubId] 가운데 하나만 준다.
class ClubInvitationView extends ConsumerStatefulWidget {
  const ClubInvitationView({super.key, this.code, this.clubId, required this.onClose, required this.onOpen});

  final String? code;
  final String? clubId;
  final VoidCallback onClose;

  /// 동아리나 내 동아리 화면의 주소를 준다.
  final ValueChanged<String> onOpen;

  @override
  ConsumerState<ClubInvitationView> createState() => _ClubInvitationViewState();
}

class _ClubInvitationViewState extends ConsumerState<ClubInvitationView> with OneRequest {
  /// 신청하거나 취소한 뒤의 상태.
  ClubInvitation? _changed;

  /// 거절된 뒤 다시 신청하려고 한다.
  bool _again = false;

  Future<void> _request() async {
    final repository = ref.read(clubOfficeRepositoryProvider), clubId = widget.clubId;
    final done = await send(() async {
      _changed = await (clubId == null
          ? repository.requestJoin(widget.code ?? '')
          : repository.requestJoinAgain(clubId));
    });
    if (!done || !mounted) return;
    AppHaptics.success();
    showNotice(context, '가입을 신청했어요');
    setState(() => _again = false);
    ref.invalidate(myClubsProvider);
  }

  Future<void> _cancel(ClubInvitation club) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '가입 신청을 취소할까요?',
      message: '초대 링크를 다시 열면 신청할 수 있어요.',
      confirmLabel: '신청 취소하기',
    );
    if (!confirmed || !mounted) return;
    if (!await send(() => ref.read(clubOfficeRepositoryProvider).cancelJoin(club.clubId)) || !mounted) return;
    showNotice(context, '신청을 취소했어요');
    ref.invalidate(myClubsProvider);
    widget.onClose();
  }

  ({String title, String message, List<_Action> actions, bool asks}) _content(ClubInvitation club) {
    final request = club.request;
    final opens = club.opensAt == null ? '다시 받기 시작하면' : '${turnTime(club.opensAt!)}부터';
    final close = (label: '닫기', onPressed: widget.onClose, neutral: true);
    if (club.joined) {
      return (
        title: '이미 ${club.name} 부원이에요',
        message: '동아리에서 공지와 행사를 확인해 보세요.',
        actions: [(label: '동아리로 가기', onPressed: () => widget.onOpen('/clubs/${club.clubId}'), neutral: false), close],
        asks: false,
      );
    }
    if (request != null && request.rejectReason == null) {
      return (
        title: '승인을 기다리고 있어요',
        message: '${club.name}에서 승인하면 알림을 보내 드릴게요.\n${requestedText(request.requestedAt)}',
        actions: [
          (label: '내 동아리 보기', onPressed: () => widget.onOpen(myClubsPath), neutral: true),
          (label: '신청 취소하기', onPressed: isBusy ? null : () => _cancel(club), neutral: true),
        ],
        asks: false,
      );
    }
    if (request?.rejectReason case final reason? when !_again) {
      return (
        title: '이번에는 함께하지 못했어요',
        message: '$reason\n${club.isAccepting ? '마음이 그대로라면 다시 신청할 수 있어요.' : '$_closed. $opens 신청할 수 있어요.'}',
        actions: [
          if (club.isAccepting) (label: '다시 신청하기', onPressed: () => setState(() => _again = true), neutral: false),
          close,
        ],
        asks: false,
      );
    }
    if (!club.isAccepting) {
      return (title: _closed, message: '$opens 같은 링크로 신청할 수 있어요.', actions: [close], asks: false);
    }
    return (
      title: '${club.name}에 가입을 신청할까요?',
      message: '회장이나 부회장이 승인하면 부원이 돼요.',
      actions: [
        (label: '가입 신청하기', onPressed: isBusy ? null : _request, neutral: false),
        (label: '신청하지 않고 나가기', onPressed: widget.onClose, neutral: true),
      ],
      asks: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final async = ref.watch(clubInvitationProvider((code: widget.code, clubId: widget.clubId)));
    final club = _changed ?? async.value;
    final error = async.isLoading ? null : async.error;
    final isEnded = error is AppException && error.statusCode == 410;
    final (:title, :message, :actions, :asks) = club != null
        ? _content(club)
        : (
            title: isEnded ? '지금은 쓸 수 없는 초대 링크예요' : '초대받은 동아리를 불러오지 못했어요',
            message: isEnded ? '동아리 운영진에게 새 링크를 받아 주세요.' : (error == null ? '' : errorMessageOf(error)),
            actions: <_Action>[(label: '닫기', onPressed: widget.onClose, neutral: true)],
            asks: false,
          );
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                spacing: AppSpace.s8,
                children: club == null && error == null
                    ? const [Skeleton(width: 64, height: 64), Skeleton(width: 220, height: 28), Skeleton(width: 140)]
                    : [
                        if (club != null) ClubLogo(name: club.name, logo: club.logo, size: 64),
                        Text(keepWords(title), textAlign: TextAlign.center, style: textTheme.headlineSmall),
                        Text(keepWords(message), textAlign: TextAlign.center, style: textTheme.bodyMedium),
                      ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s24),
          for (final (index, (:label, :onPressed, :neutral)) in actions.indexed) ...[
            if (index > 0) const SizedBox(height: AppSpace.s8),
            AppButton(label: label, neutral: neutral, onPressed: onPressed),
          ],
          if (asks) ...[
            const SizedBox(height: AppSpace.s16),
            const ClubNote('신청하면 운영진에게 이름, 학번, 학과가 보여요.'),
            const ClubNote('부원이 되면 다른 부원에게 입학 연도, 학과, 이름이 보여요.'),
          ],
        ],
      ),
    );
  }
}
