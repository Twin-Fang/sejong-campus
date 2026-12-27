import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../domain/entities/popup_notice.dart';

enum PopupChoice { hide, detail }

/// "닫기"나 창 밖을 누르면 null이다.
Future<PopupChoice?> showPopupNotice(BuildContext context, PopupNotice notice) => showDialog<PopupChoice>(
  context: context,
  builder: (context) {
    final textTheme = Theme.of(context).textTheme;
    final hasLink = notice.url != null;
    // 큰 글자에서는 버튼 이름이 끊기지 않게 위아래로 놓는다
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final hide = AppButton(label: '다시 보지 않기', neutral: true, onPressed: () => Navigator.pop(context, PopupChoice.hide));
    final close = AppButton(label: '닫기', neutral: hasLink, onPressed: () => Navigator.pop(context));
    return Dialog(
      backgroundColor: context.colors.bgFloating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r6)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s24, AppSpace.s28, AppSpace.s24, AppSpace.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 글이 길어도 버튼은 늘 보이게 글만 밀어 본다
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpace.s8,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(keepWords(notice.title), textAlign: TextAlign.center, style: textTheme.titleLarge),
                      ),
                      Text(keepWords(notice.body), textAlign: TextAlign.center, style: textTheme.bodyMedium),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.s24),
              if (hasLink) ...[
                AppButton(label: '자세히 보기', onPressed: () => Navigator.pop(context, PopupChoice.detail)),
                const SizedBox(height: AppSpace.s8),
              ],
              if (large) ...[
                hide,
                const SizedBox(height: AppSpace.s8),
                close,
              ] else
                Row(
                  spacing: AppSpace.s8,
                  children: [
                    Expanded(flex: 3, child: hide),
                    Expanded(flex: 2, child: close),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  },
);
