import 'package:flutter/material.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/exam.dart';

typedef ExamRefundRequest = ({ExamRefundReason reason, String detail});

const _maxDetail = 200;

/// 환불을 요청하는 이유를 고른다. '다른 이유예요'는 글을 꼭 적는다.
class ExamRefundSheet extends StatefulWidget {
  const ExamRefundSheet({super.key});

  @override
  State<ExamRefundSheet> createState() => _ExamRefundSheetState();
}

class _ExamRefundSheetState extends State<ExamRefundSheet> {
  ExamRefundReason? _reason;
  String _detail = '';

  @override
  Widget build(BuildContext context) {
    final reason = _reason;
    final ready = reason != null && (reason != ExamRefundReason.other || _detail.trim().isNotEmpty);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s16,
        children: [
          Semantics(header: true, child: Text('왜 환불을 요청해요?', style: Theme.of(context).textTheme.titleLarge)),
          Wrap(
            spacing: AppSpace.s8,
            runSpacing: AppSpace.s8,
            children: [
              for (final it in ExamRefundReason.values)
                AppChip(label: it.label, selected: it == reason, onTap: () => setState(() => _reason = it)),
            ],
          ),
          if (reason == ExamRefundReason.other)
            AppTextField(
              label: '어떤 점이 문제였어요?',
              maxLength: _maxDetail,
              minLines: 2,
              maxLines: 4,
              onChanged: (value) => setState(() => _detail = value),
            ),
          AppButton(
            label: '환불 요청하기',
            onPressed: ready ? () => Navigator.pop(context, (reason: reason, detail: _detail.trim())) : null,
          ),
        ],
      ),
    );
  }
}
