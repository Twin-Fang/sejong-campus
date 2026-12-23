import 'package:flutter/material.dart';

import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/search_drop.dart';

// 서버 SearchRequest의 @Size(max = 300)과 맞춘다
const _maxLength = 300;

// 바탕과 돋보기는 물방울(SearchDropPainter)이 그리고, 글은 돋보기 오른쪽에서 시작한다
const _minHeight = 54.0;
const _textLeft = 54.0;

const _arrowPath = 'M5 12h14M13 6l6 6-6 6';

/// 화면 아래에 붙는 질문 칸. 빈 질문과 긴 질문은 보내지 않고 칸에 남긴다.
class Composer extends StatelessWidget {
  const Composer({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.fieldKey,
    required this.drop,
    required this.contents,
    required this.busy,
    required this.onAsk,
  });

  final TextEditingController controller;
  final FocusNode focusNode;

  /// 물방울이 닿을 자리([fieldKey])와 그 물방울.
  final GlobalKey fieldKey;
  final SearchDropPainter drop;

  /// 글과 버튼이 나타나는 정도.
  final Animation<double> contents;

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
          spacing: AppSpace.s8,
          children: [
            CustomPaint(
              key: fieldKey,
              painter: drop,
              child: Container(
                constraints: const BoxConstraints(minHeight: _minHeight),
                padding: const EdgeInsets.fromLTRB(_textLeft, AppSpace.s2, AppSpace.s6, AppSpace.s2),
                child: FadeTransition(
                  opacity: contents,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    spacing: AppSpace.s8,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: controller,
                          focusNode: focusNode,
                          minLines: 1,
                          maxLines: 5,
                          style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.regular),
                          decoration: InputDecoration(
                            hintText: '교내 정보를 물어보세요',
                            hintStyle: textTheme.bodyLarge?.copyWith(
                              color: colors.fgPlaceholder,
                              fontWeight: AppFont.regular,
                            ),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpace.s2),
                        child: IconButton.filled(
                          tooltip: '묻기',
                          onPressed: enabled
                              ? () {
                                  AppHaptics.light();
                                  onAsk(question);
                                }
                              : null,
                          style: IconButton.styleFrom(
                            backgroundColor: colors.fgBrand,
                            disabledBackgroundColor: colors.bgNeutralWeak,
                          ),
                          icon: LineIcon(_arrowPath, size: 22, color: enabled ? AppColors.onSolid : colors.fgSubtle),
                        ),
                      ),
                    ],
                  ),
                ),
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
