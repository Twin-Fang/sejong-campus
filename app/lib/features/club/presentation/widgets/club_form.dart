import 'package:flutter/material.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/leave_guard.dart';
import '../../../../core/widgets/notice_toast.dart';

/// 입력 칸을 늘어놓고 아래에 보내기 버튼을 둔 폼. [onSubmit]이 끝나면 [doneMessage]를 알리고 앞 화면으로 돌아간다.
class ClubForm extends StatefulWidget {
  const ClubForm({
    super.key,
    required this.children,
    required this.submitLabel,
    required this.doneMessage,
    required this.onSubmit,
    required this.isChanged,
  });

  final List<Widget> children;
  final String submitLabel;
  final String doneMessage;
  final Future<void> Function() onSubmit;

  /// 적은 것이 처음과 다른지. 다르면 나가기 전에 묻는다.
  final bool Function() isChanged;

  @override
  State<ClubForm> createState() => _ClubFormState();
}

class _ClubFormState extends State<ClubForm> {
  bool _sending = false;

  Future<void> _submit() async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _sending = true);
    try {
      await widget.onSubmit();
      if (!mounted) return;
      AppHaptics.success();
      showNotice(context, widget.doneMessage);
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      AppHaptics.error();
      showErrorNotice(context, errorMessageOf(error));
      setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LeaveGuard(
      isChanged: widget.isChanged,
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpace.s20),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.s20,
                children: widget.children,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s20),
            child: AppButton(label: _sending ? '보내고 있어요' : widget.submitLabel, onPressed: _sending ? null : _submit),
          ),
        ],
      ),
    );
  }
}
