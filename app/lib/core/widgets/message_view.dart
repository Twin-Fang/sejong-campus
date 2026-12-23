import 'package:flutter/material.dart';

import '../errors/app_exception.dart';
import '../keep_words.dart';
import '../theme/app_colors.dart';
import '../theme/app_space.dart';
import 'app_button.dart';
import 'solid_art.dart';
import 'solid_scenes.dart';

/// 보여 줄 내용이 없거나 불러오지 못했을 때의 안내. 행동 버튼은 화면 아래에 둔다.
class MessageView extends StatelessWidget {
  const MessageView({super.key, required this.message, this.title, this.scene, this.actionLabel, this.onAction});

  /// 불러오지 못했을 때. 서버가 낸 오류면 고깔, 닿지 못했으면 플러그가 움직인다.
  MessageView.error(Object error, {super.key, this.title, required VoidCallback onRetry})
    : message = errorMessageOf(error),
      scene = error is AppException && (error.statusCode ?? 0) >= 500 ? SolidScene.crash : SolidScene.fail,
      actionLabel = '다시 시도하기',
      onAction = onRetry;

  final String message;
  final String? title;
  final SolidScene? scene;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final label = actionLabel, title = this.title, scene = this.scene;
    return Padding(
      padding: const EdgeInsets.all(AppSpace.s20),
      child: Column(
        children: [
          Expanded(
            child: Center(
              // 글자를 크게 쓰거나 화면이 낮으면 안에서 스크롤한다
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (scene != null) ...[SolidArt(scene), const SizedBox(height: AppSpace.s20)],
                    if (title != null) ...[
                      Text(keepWords(title), textAlign: TextAlign.center, style: textTheme.titleLarge),
                      const SizedBox(height: AppSpace.s8),
                    ],
                    Text(
                      keepWords(message),
                      textAlign: TextAlign.center,
                      style: textTheme.bodyLarge?.copyWith(color: context.colors.fgMuted),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (label != null) AppButton(label: label, onPressed: onAction),
        ],
      ),
    );
  }
}
