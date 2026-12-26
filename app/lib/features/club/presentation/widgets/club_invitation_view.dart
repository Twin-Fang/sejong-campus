import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../club_providers.dart';
import '../providers/club_data_providers.dart';
import 'club_logo.dart';
import 'club_member_view.dart';

/// 초대받은 동아리에 들어갈지 묻는다. QR을 찍은 뒤의 판과, 링크로 연 화면이 함께 쓴다.
class ClubInvitationView extends ConsumerStatefulWidget {
  const ClubInvitationView({super.key, required this.code, required this.onClose, required this.onOpen});

  final String code;
  final VoidCallback onClose;

  /// 부원이 됐거나 이미 부원인 동아리의 id를 준다.
  final ValueChanged<String> onOpen;

  @override
  ConsumerState<ClubInvitationView> createState() => _ClubInvitationViewState();
}

class _ClubInvitationViewState extends ConsumerState<ClubInvitationView> with OneRequest {
  Future<void> _join() async {
    String? clubId;
    await send(() async => clubId = await ref.read(clubOfficeRepositoryProvider).join(widget.code));
    if (clubId == null || !mounted) return;
    AppHaptics.success();
    showNotice(context, '부원이 됐어요');
    refreshPeople(ref, clubId!);
    widget.onOpen(clubId!);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final async = ref.watch(clubInvitationProvider(widget.code)), invitation = async.value;
    final error = async.isLoading ? null : async.error;
    final (title, message) = invitation == null
        ? ('동아리에 들어가지 못했어요', error == null ? '' : errorMessageOf(error))
        : invitation.joined
        ? ('이미 ${invitation.name} 부원이에요', '동아리에서 공지와 행사를 확인해 보세요.')
        : ('${invitation.name}에 들어갈까요?', '바로 부원이 돼요. 부원에게는 입학 연도, 학과, 이름이 보이고, 운영진에게는 학번도 보여요.');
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
                children: invitation == null && error == null
                    ? const [Skeleton(width: 64, height: 64), Skeleton(width: 220, height: 28), Skeleton(width: 140)]
                    : [
                        if (invitation != null) ClubLogo(name: invitation.name, logo: invitation.logo, size: 64),
                        Text(keepWords(title), textAlign: TextAlign.center, style: textTheme.headlineSmall),
                        Text(keepWords(message), textAlign: TextAlign.center, style: textTheme.bodyMedium),
                      ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s24),
          if (invitation != null)
            AppButton(
              label: invitation.joined ? '동아리 보기' : '부원으로 들어가기',
              onPressed: isBusy ? null : (invitation.joined ? () => widget.onOpen(invitation.clubId) : _join),
            ),
          const SizedBox(height: AppSpace.s8),
          AppButton(
            label: invitation == null || invitation.joined ? '닫기' : '들어가지 않고 나가기',
            neutral: true,
            onPressed: widget.onClose,
          ),
        ],
      ),
    );
  }
}
