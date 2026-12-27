import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/providers/me_provider.dart';
import '../../../auth/presentation/widgets/auth_layout.dart';

/// 하고 싶은 일을 적고, 고치고, 지우는 화면. 평점과 어학 점수를 고치는 화면과 같은 모양이다.
class CareerGoalEditor extends ConsumerStatefulWidget {
  const CareerGoalEditor({super.key, required this.initial, required this.onClose});

  final String initial;
  final VoidCallback onClose;

  @override
  ConsumerState<CareerGoalEditor> createState() => _CareerGoalEditorState();
}

class _CareerGoalEditorState extends ConsumerState<CareerGoalEditor> {
  late final _goal = TextEditingController(text: widget.initial);
  bool _busy = false;

  @override
  void dispose() {
    _goal.dispose();
    super.dispose();
  }

  /// [goal]이 null이면 지운다.
  Future<void> _save(String? goal, String done) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(meProvider.notifier).save((repository) => repository.saveCareerGoal(goal));
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy = false);
      showErrorNotice(context, errorMessageOf(error));
      return;
    }
    if (!mounted) return;
    showNotice(context, done);
    widget.onClose();
  }

  void _submit() {
    final goal = _goal.text.trim();
    goal.isEmpty ? showErrorNotice(context, '하고 싶은 일을 적어 주세요.') : _save(goal, '저장했어요');
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AuthLayout(
      footer: [
        PrevNextRow(
          prev: AppButton(label: '닫기', neutral: true, onPressed: widget.onClose),
          next: AppButton(label: '저장하기', neutral: _goal.text.trim().isEmpty, onPressed: _busy ? null : _submit),
        ),
        if (widget.initial.isNotEmpty)
          AppLinkButton(label: '적은 값 지우기', onPressed: _busy ? null : () => _save(null, '적은 값을 지웠어요')),
      ],
      children: [
        Text('어떤 일을 하고 싶어요?', style: textTheme.headlineMedium),
        const SizedBox(height: AppSpace.s12),
        Text('적어 두면 맞는 소식을 먼저 챙겨 드려요.', style: textTheme.bodyMedium),
        const SizedBox(height: AppSpace.s24),
        AppTextField(
          controller: _goal,
          hint: '예: 백엔드 개발자',
          maxLength: 100,
          textInputAction: TextInputAction.done,
          autofocus: true,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _submit(),
        ),
      ],
    );
  }
}
