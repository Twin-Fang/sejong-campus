import 'package:flutter/material.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../domain/entities/answer_feedback.dart';

const _thumbPath =
    'M7 10v12M15 5.88 14 10h5.83a2 2 0 0 1 1.92 2.56l-2.33 8A2 2 0 0 1 17.5 22H4a2 2 0 0 1-2-2v-8a2 2 0 0 1 2-2h2.76'
    'a2 2 0 0 0 1.79-1.11L12 2a3.13 3.13 0 0 1 3 3.88Z';

/// 답변 아래의 좋아요와 싫어요. 싫어요를 고르면 이유도 고를 수 있고, 고른 것을 다시 누르면 취소한다.
class AnswerFeedbackBar extends StatefulWidget {
  const AnswerFeedbackBar({super.key, required this.feedback, required this.onRate});

  final AnswerFeedback feedback;
  final Future<void> Function(AnswerFeedback feedback) onRate;

  @override
  State<AnswerFeedbackBar> createState() => _AnswerFeedbackBarState();
}

class _AnswerFeedbackBarState extends State<AnswerFeedbackBar> {
  // 저장 순서가 뒤바뀌지 않게 하나씩 보낸다
  bool _saving = false;

  Future<void> _rate(AnswerFeedback next) async {
    setState(() => _saving = true);
    if (next.rating == AnswerRating.dislike) _showReasons();
    try {
      await widget.onRate(next);
    } catch (error) {
      AppHaptics.error();
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // 이유가 화면 아래로 가려지지 않게 한다
  void _showReasons() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) Scrollable.ensureVisible(context, alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
  });

  Widget _thumb(AnswerRating rating, String label) {
    final selected = widget.feedback.rating == rating;
    return IconButton(
      tooltip: label,
      isSelected: selected,
      // 누르는 자리를 줄이지 않고 아이콘만 본문과 같은 곳에서 시작하게 한다
      style: IconButton.styleFrom(padding: EdgeInsets.zero, alignment: Alignment.centerLeft),
      onPressed: _saving
          ? null
          : () {
              AppHaptics.select();
              _rate(selected ? const AnswerFeedback() : AnswerFeedback(rating: rating));
            },
      icon: RotatedBox(
        quarterTurns: rating == AnswerRating.like ? 0 : 2,
        child: LineIcon(
          _thumbPath,
          size: AppSpace.s20,
          filled: selected,
          color: selected ? context.colors.fgBrand : context.colors.fgSubtle,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = widget.feedback.reason;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [_thumb(AnswerRating.like, '좋아요'), _thumb(AnswerRating.dislike, '싫어요')]),
        if (widget.feedback.rating == AnswerRating.dislike) ...[
          Text('어떤 점이 아쉬웠어요?', style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: AppSpace.s8),
          Wrap(
            spacing: AppSpace.s8,
            runSpacing: AppSpace.s8,
            children: [
              for (final reason in AnswerFeedbackReason.values)
                AppChip(
                  label: reason.label,
                  selected: reason == current,
                  onTap: _saving
                      ? null
                      : () => _rate(
                          AnswerFeedback(rating: AnswerRating.dislike, reason: reason == current ? null : reason),
                        ),
                ),
            ],
          ),
          const SizedBox(height: AppSpace.s8),
        ],
      ],
    );
  }
}
