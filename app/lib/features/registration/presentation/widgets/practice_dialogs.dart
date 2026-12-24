import 'package:flutter/material.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/registration.dart';

// 창의 제목과 버튼 이름은 학교 수강신청 화면의 말을 그대로 쓴다
const _messages = {
  Outcome.success: '과목이 신청되었습니다. 수강신청내역을 재조회 하시겠습니까?',
  Outcome.full: '수강 여석이 없습니다!',
  Outcome.wrongCode: '입력하신 코드가 일치하지 않습니다.',
  Outcome.already: '이미 수강신청된 과목입니다!',
};

/// 코드를 받는다. 맞게 넣었으면 true, 틀렸으면 false, 닫으면 null이다.
Future<bool?> showCodeDialog(BuildContext context) =>
    showDialog<bool>(context: context, builder: (_) => const _CodeDialog());

Future<bool> showApplyDialog(BuildContext context, String name) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => _PracticeDialog(
        title: '선택한 과목을 수강신청 하시겠습니까?',
        message: '교과목명: $name',
        cancelLabel: '취소',
        confirmLabel: '확인',
        onConfirm: () => Navigator.pop(context, true),
      ),
    ) ??
    false;

/// 신청 결과를 알린다. 내역을 재조회하겠다고 하면 true다.
Future<bool> showOutcomeDialog(BuildContext context, Outcome outcome) async {
  final success = outcome == Outcome.success;
  return await showDialog<bool>(
        context: context,
        builder: (context) => _PracticeDialog(
          title: _messages[outcome]!,
          message: success ? '확인을 누르면 접속대기를 다시 해야 해요. 취소하면 바로 다음 과목을 신청할 수 있어요.' : null,
          cancelLabel: success ? '취소' : null,
          confirmLabel: '확인',
          onConfirm: () => Navigator.pop(context, success),
        ),
      ) ??
      false;
}

class _CodeDialog extends StatefulWidget {
  const _CodeDialog();

  @override
  State<_CodeDialog> createState() => _CodeDialogState();
}

class _CodeDialogState extends State<_CodeDialog> {
  final _code = newCode();
  final _typed = TextEditingController();

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  void _submit() {
    final typed = _typed.text.trim();
    if (typed.isNotEmpty) Navigator.pop(context, typed == _code);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return _PracticeDialog(
      title: '매크로방지 코드입력',
      cancelLabel: '닫기',
      confirmLabel: '코드입력',
      onConfirm: _submit,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s16,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpace.s12),
            decoration: BoxDecoration(color: colors.bgNeutralWeak, borderRadius: BorderRadius.circular(AppRadius.r3)),
            child: Text(
              _code,
              semanticsLabel: '생성된 코드 ${_code.split('').join(' ')}',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(letterSpacing: AppSpace.s8),
            ),
          ),
          // 학교 화면처럼 숫자만 키보드로 넣고, 코드입력은 눌러야 한다
          AppTextField(
            label: '생성된 코드 입력',
            controller: _typed,
            keyboardType: TextInputType.number,
            maxLength: 4,
            autofocus: true,
          ),
        ],
      ),
    );
  }
}

class _PracticeDialog extends StatelessWidget {
  const _PracticeDialog({
    required this.title,
    required this.confirmLabel,
    required this.onConfirm,
    this.message,
    this.cancelLabel,
    this.child,
  });

  final String title;
  final String? message;
  final Widget? child;
  final String? cancelLabel;
  final String confirmLabel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Dialog(
      backgroundColor: context.colors.bgFloating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.r6)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpace.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(keepWords(title), textAlign: TextAlign.center, style: textTheme.titleLarge),
              if (message case final message?) ...[
                const SizedBox(height: AppSpace.s8),
                Text(keepWords(message), textAlign: TextAlign.center, style: textTheme.bodyMedium),
              ],
              if (child case final child?) ...[const SizedBox(height: AppSpace.s16), child],
              const SizedBox(height: AppSpace.s24),
              Row(
                spacing: AppSpace.s8,
                children: [
                  if (cancelLabel case final label?)
                    Expanded(
                      child: AppButton(label: label, neutral: true, onPressed: () => Navigator.pop(context)),
                    ),
                  Expanded(
                    child: AppButton(label: confirmLabel, onPressed: onConfirm),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
