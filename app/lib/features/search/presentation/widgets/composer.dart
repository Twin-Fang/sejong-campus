import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/line_icon.dart';

// 서버 SearchRequest의 @Size(max = 300)과 맞춘다
const _maxLength = 300;

const _arrowPath = 'M5 12h14M13 6l6 6-6 6';

/// 화면 아래에 붙는 질문 칸. 빈 질문과 긴 질문은 보내지 않고 칸에 남긴다.
class Composer extends StatelessWidget {
  const Composer({super.key, required this.controller, required this.busy, required this.onAsk});

  final TextEditingController controller;

  /// 답을 기다리는 동안에는 묻기를 막는다.
  final bool busy;
  final ValueChanged<String> onAsk;

  static bool canSend(String question) => question.isNotEmpty && question.length <= _maxLength;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, value, _) {
        final question = value.text.trim();
        final enabled = !busy && canSend(question);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(18, 2, 6, 2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: colors.fgNeutral, width: 1.5),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 8,
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      minLines: 1,
                      maxLines: 5,
                      style: textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w400),
                      decoration: InputDecoration(
                        hintText: '교내 정보를 물어보세요',
                        hintStyle: textTheme.bodyLarge?.copyWith(
                          color: colors.fgPlaceholder,
                          fontWeight: FontWeight.w400,
                        ),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: IconButton.filled(
                      tooltip: '묻기',
                      onPressed: enabled ? () => onAsk(question) : null,
                      style: IconButton.styleFrom(
                        backgroundColor: colors.fgBrand,
                        disabledBackgroundColor: colors.bgNeutralWeak,
                      ),
                      icon: LineIcon(_arrowPath, size: 22, color: enabled ? Colors.white : colors.fgSubtle),
                    ),
                  ),
                ],
              ),
            ),
            if (question.length > _maxLength)
              Text(
                '질문을 1자 이상 300자 이하로 적어 주세요. ${question.length}/$_maxLength',
                style: textTheme.bodyMedium?.copyWith(color: colors.fgCritical),
              ),
          ],
        );
      },
    );
  }
}
