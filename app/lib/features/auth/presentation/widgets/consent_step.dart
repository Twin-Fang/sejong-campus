import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/links/site_pages.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/solid_art.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../consent_uses.dart';
import 'auth_layout.dart';

/// 첫 설정의 첫 단계: 무엇을 어디에 쓰는지 보여 주고 동의를 받는다.
class ConsentStep extends StatelessWidget {
  const ConsentStep({
    super.key,
    required this.header,
    required this.items,
    required this.onAgree,
    required this.onDecline,
  });

  final Widget header;
  final List<String> items;
  final VoidCallback onAgree;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AuthLayout(
      header: header,
      footer: [
        AppButton(label: '동의하고 계속하기', onPressed: onAgree),
        AppLinkButton(label: '동의하지 않고 나가기', onPressed: onDecline),
      ],
      children: [
        const Center(child: SolidArt(SolidScene.saved, height: stepArtHeight)),
        const SizedBox(height: AppSpace.s12),
        Text('반가워요.\n이 정보를 저장해도 될까요?', style: textTheme.headlineMedium),
        const SizedBox(height: AppSpace.s16),
        for (final (index, use) in consentUses(items).indexed) ...[
          if (index > 0) const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s16,
              children: [
                LineIcon(use.iconPath, color: context.colors.fgMuted),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpace.s2,
                    children: [
                      Text(use.title, style: textTheme.bodyLarge),
                      Text(keepWords(use.detail), style: textTheme.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        AppLinkButton(label: '개인정보처리방침 보기', onPressed: () => openSitePage(context, privacyUrl)),
      ],
    );
  }
}
