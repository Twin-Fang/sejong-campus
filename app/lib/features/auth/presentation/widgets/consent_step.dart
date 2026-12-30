import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/solid_art.dart';
import '../../../../core/widgets/solid_scenes.dart';
import '../consent_uses.dart';
import 'auth_layout.dart';

/// 첫 설정의 첫 단계: 좋은 점을 보여 주고 동의를 받는다. 동의 내용은 "자세히"에서 보인다.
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
        Text(keepWords('반가워요.\n세종캠퍼스를 시작해 볼까요?'), style: textTheme.headlineMedium),
        const SizedBox(height: AppSpace.s16),
        for (final (index, benefit) in benefits.indexed) ...[
          if (index > 0) const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.s16,
              children: [
                LineIcon(benefit.iconPath, color: context.colors.fgMuted),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpace.s2,
                    children: [
                      Text(benefit.title, style: textTheme.bodyLarge),
                      Text(keepWords(benefit.about), style: textTheme.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpace.s8),
        const Divider(),
        Row(
          children: [
            Expanded(child: Text('개인정보 수집·이용 동의 (필수)', style: textTheme.bodyLarge)),
            AppLinkButton(
              label: '자세히',
              onPressed: () => showAppBottomSheet<void>(context, builder: (_) => _ConsentSheet(items: items)),
            ),
          ],
        ),
      ],
    );
  }
}

/// 무엇을 어디에 쓰고 언제 지우는지 적은 판.
class _ConsentSheet extends StatelessWidget {
  const _ConsentSheet({required this.items});

  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    Widget heading(String title) => Padding(
      padding: const EdgeInsets.only(top: AppSpace.s16, bottom: AppSpace.s2),
      child: Text(title, style: textTheme.bodyLarge),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text('개인정보 수집·이용 동의', style: textTheme.titleLarge)),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  heading('쓰는 곳과 정보'),
                  for (final use in consentUses(items))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: AppSpace.s2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: AppSpace.s12,
                        children: [
                          Expanded(flex: 2, child: Text(keepWords(use.title), style: textTheme.bodyMedium)),
                          Expanded(
                            flex: 3,
                            child: Text(
                              keepWords(use.detail),
                              style: textTheme.bodyMedium?.copyWith(color: context.colors.fgNeutral),
                            ),
                          ),
                        ],
                      ),
                    ),
                  for (final note in consentNotes) ...[
                    heading(note.title),
                    Text(keepWords(note.about), style: textTheme.bodyMedium),
                  ],
                  AppLinkButton(label: '개인정보처리방침 보기', onPressed: () => context.push('/privacy')),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s16),
          AppButton(label: '닫기', neutral: true, onPressed: () => Navigator.pop(context)),
        ],
      ),
    );
  }
}
