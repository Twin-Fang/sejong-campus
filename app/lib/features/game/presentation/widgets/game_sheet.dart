import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';

/// 아래에서 올라오는 창의 내용. 제목 아래가 길면 안에서 스크롤하고 [footer]의 버튼은 아래에 붙는다.
class GameSheet extends StatelessWidget {
  const GameSheet({super.key, required this.title, this.message, required this.children, this.footer = const []});

  final String title;
  final String? message;
  final List<Widget> children;
  final List<Widget> footer;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(keepWords(title), style: textTheme.titleLarge?.copyWith(fontSize: AppFont.s21)),
                ),
                if (message case final message?) ...[
                  const SizedBox(height: AppSpace.s6),
                  Text(keepWords(message), style: textTheme.bodyMedium?.copyWith(fontSize: AppFont.s16)),
                ],
                const SizedBox(height: AppSpace.s12),
                ...children,
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s16, AppSpace.s20, AppSpace.s16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: AppSpace.s8, children: footer),
        ),
      ],
    );
  }
}
