import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/presentation/widgets/auth_layout.dart';
import '../../../chat/presentation/pages/chat_list_page.dart' show chatIconPath;
import '../../../community/presentation/community_labels.dart';
import '../../group_chat_providers.dart';

/// 초대받은 팀 채팅방에 들어갈지 묻는다. QR을 찍은 뒤의 판과, 링크로 연 화면이 함께 쓴다.
class InvitationView extends ConsumerStatefulWidget {
  const InvitationView({super.key, required this.code, required this.onClose, required this.onJoined});

  final String code;
  final VoidCallback onClose;

  /// 들어간 채팅방의 id를 준다. 이미 들어가 있던 방이어도 부른다.
  final ValueChanged<String> onJoined;

  @override
  ConsumerState<InvitationView> createState() => _InvitationViewState();
}

class _InvitationViewState extends ConsumerState<InvitationView> {
  bool _busy = false;

  Future<void> _join() async {
    setState(() => _busy = true);
    String? roomId;
    await attempt(context, () async => roomId = await ref.read(groupChatRepositoryProvider).join(widget.code));
    if (!mounted) return;
    setState(() => _busy = false);
    if (roomId case final roomId?) {
      AppHaptics.success();
      widget.onJoined(roomId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final async = ref.watch(invitationProvider(widget.code));
    final invitation = async.value;
    final roomId = invitation?.roomId;
    final failed = async.hasError && !async.isLoading;
    final close = AppButton(label: '닫기', neutral: true, onPressed: widget.onClose);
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
                children: invitation != null
                    ? [
                        const LineIcon(chatIconPath, size: 48),
                        Text(
                          keepWords(
                            roomId == null ? '${invitation.name} 채팅방에 들어갈까요?' : '${invitation.name} 채팅방에 이미 들어와 있어요',
                          ),
                          textAlign: TextAlign.center,
                          style: textTheme.titleLarge?.copyWith(fontSize: AppFont.s21),
                        ),
                        Text(
                          keepWords(
                            '${invitation.memberCount}명이 함께 있어요.'
                            '${roomId == null ? ' 들어가면 내 이름과 학과가 보여요.' : ''}',
                          ),
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium,
                        ),
                      ]
                    : failed
                    ? [
                        const SizedBox(height: AppSpace.s16),
                        Text(
                          keepWords(errorMessageOf(async.error!)),
                          textAlign: TextAlign.center,
                          style: textTheme.bodyLarge,
                        ),
                      ]
                    : const [Skeleton(width: 220, height: 28), Skeleton(width: 140)],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s24),
          if (invitation == null)
            close
          else
            PrevNextRow(
              prev: close,
              next: AppButton(
                label: roomId == null ? '들어가기' : '대화 보기',
                onPressed: _busy ? null : (roomId == null ? _join : () => widget.onJoined(roomId)),
              ),
            ),
        ],
      ),
    );
  }
}
