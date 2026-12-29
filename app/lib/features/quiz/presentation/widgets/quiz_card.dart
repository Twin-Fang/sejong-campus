import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../domain/entities/quiz.dart';
import '../quiz_labels.dart';

/// 채팅방에 보낸 퀴즈. 방이면 들어가는 버튼을, 결과면 1위부터 3위까지를 보인다.
/// 메시지 하나로 묶어 읽으므로 들어가는 동작은 메시지에도 둔다.
class QuizCard extends StatelessWidget {
  const QuizCard(this.shared, {super.key, required this.onEnter});

  final SharedQuiz shared;
  final VoidCallback onEnter;

  @override
  Widget build(BuildContext context) {
    final SharedQuiz(:name, :questionCount, :isNicknameAllowed, :round, :title, :detail) = shared;
    final colors = context.colors, textTheme = Theme.of(context).textTheme, isRoom = round == null;
    final small = textTheme.labelSmall?.copyWith(color: colors.fgMuted, height: 1.5);
    final note = isRoom ? nameRule(isNicknameAllowed: isNicknameAllowed) : detail;
    return Container(
      width: 250,
      padding: const EdgeInsets.fromLTRB(AppSpace.s16, AppSpace.s12, AppSpace.s16, AppSpace.s14),
      decoration: BoxDecoration(
        color: colors.bgDefault,
        border: Border.all(color: colors.strokeWeak),
        borderRadius: BorderRadius.circular(AppRadius.r4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${isRoom ? '퀴즈 방' : '$name 결과'} · $questionCount문제', style: small),
          Text(keepWords(isRoom ? name : title), style: textTheme.titleLarge?.copyWith(fontWeight: AppFont.extraBold)),
          if (note.isNotEmpty) Text(keepWords(note), style: small),
          if (isRoom) ...[
            const SizedBox(height: AppSpace.s10),
            ExcludeSemantics(
              child: AppButton(label: '함께 풀기', compact: true, onPressed: onEnter),
            ),
          ],
        ],
      ),
    );
  }
}
