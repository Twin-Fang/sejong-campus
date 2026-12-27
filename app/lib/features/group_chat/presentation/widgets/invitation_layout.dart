import 'package:flutter/material.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../auth/presentation/widgets/auth_layout.dart';

/// 초대받은 곳에 들어갈지 묻는 모양. 팀 채팅방과 약속이 함께 쓴다.
class InvitationLayout extends StatelessWidget {
  const InvitationLayout({
    super.key,
    required this.icon,
    required this.invitation,
    required this.error,
    required this.actionLabel,
    required this.onAction,
    required this.onClose,
  });

  /// 24x24 선 그림.
  final String icon;

  /// 받는 중이거나 받지 못했으면 null이다.
  final ({String title, String message})? invitation;
  final Object? error;
  final String actionLabel;
  final VoidCallback? onAction;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final invitation = this.invitation;
    final close = AppButton(label: '닫기', neutral: true, onPressed: onClose);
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
                        LineIcon(icon, size: 48),
                        Text(
                          keepWords(invitation.title),
                          textAlign: TextAlign.center,
                          style: textTheme.titleLarge?.copyWith(fontSize: AppFont.s21),
                        ),
                        Text(keepWords(invitation.message), textAlign: TextAlign.center, style: textTheme.bodyMedium),
                      ]
                    : error != null
                    ? [
                        const SizedBox(height: AppSpace.s16),
                        Text(
                          keepWords(errorMessageOf(error!)),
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
              next: AppButton(label: actionLabel, onPressed: onAction),
            ),
        ],
      ),
    );
  }
}
