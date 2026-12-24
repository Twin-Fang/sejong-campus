import 'package:flutter/material.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../domain/entities/answer_feedback.dart';
import '../../domain/entities/search_answer.dart';
import 'answer_view.dart';

/// 두 답을 위아래로 보여 주고 더 나은 쪽을 고르게 한다. 어느 답이 새 지침으로 만든 것인지는 알리지 않는다.
class AnswerChoice extends StatefulWidget {
  const AnswerChoice({
    super.key,
    required this.historyId,
    required this.current,
    required this.candidate,
    required this.onChoose,
  });

  final String historyId;
  final SearchAnswer current;
  final SearchAnswer candidate;
  final Future<void> Function(AnswerVersion version) onChoose;

  @override
  State<AnswerChoice> createState() => _AnswerChoiceState();
}

class _AnswerChoiceState extends State<AnswerChoice> {
  bool _saving = false;

  // 자리는 질문마다 섞되 다시 그려도 바뀌지 않게 무작위로 만들어진 기록 번호로 정한다
  List<AnswerVersion> get _order =>
      widget.historyId.codeUnits.last.isOdd ? AnswerVersion.values : AnswerVersion.values.reversed.toList();

  Future<void> _choose(AnswerVersion version) async {
    AppHaptics.select();
    setState(() => _saving = true);
    try {
      await widget.onChoose(version);
    } catch (error) {
      AppHaptics.error();
      if (mounted) showErrorNotice(context, errorMessageOf(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(keepWords('어느 답변이 더 좋아요?'), style: textTheme.titleLarge)),
        for (final (index, version) in _order.indexed) ...[
          Divider(height: AppSpace.s40, thickness: 1, color: context.colors.strokeWeak),
          Semantics(header: true, child: Text('답변 ${index + 1}', style: textTheme.titleLarge)),
          const SizedBox(height: AppSpace.s8),
          AnswerView(
            key: ValueKey(version),
            answer: version == AnswerVersion.current ? widget.current : widget.candidate,
          ),
          const SizedBox(height: AppSpace.s12),
          AppButton(label: '답변 ${index + 1} 고르기', neutral: true, onPressed: _saving ? null : () => _choose(version)),
        ],
      ],
    );
  }
}
