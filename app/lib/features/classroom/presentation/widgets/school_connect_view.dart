import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/widgets/auth_layout.dart';
import '../../classroom_providers.dart';

/// 학교 접속이 끊겼을 때 비밀번호를 다시 받는 화면. 저장한 비밀번호가 없거나 학교가 거절했을 때 나온다.
class SchoolConnectView extends ConsumerStatefulWidget {
  const SchoolConnectView({super.key, required this.onConnected});

  final VoidCallback onConnected;

  @override
  ConsumerState<SchoolConnectView> createState() => _SchoolConnectViewState();
}

class _SchoolConnectViewState extends ConsumerState<SchoolConnectView> {
  final _password = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    if (_password.text.isEmpty) return showErrorNotice(context, '포털 비밀번호를 입력해 주세요.');
    setState(() => _busy = true);
    try {
      await ref.read(classroomRepositoryProvider).connectSchool(_password.text);
      if (mounted) widget.onConnected();
    } catch (error) {
      if (!mounted) return;
      _password.clear();
      showErrorNotice(context, errorMessageOf(error));
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AuthLayout(
      footer: [
        AppButton(label: _busy ? '연결하고 있어요' : '연결하고 계속하기', onPressed: _busy ? null : _submit),
        Text(
          keepWords('비밀번호는 암호화해서 보관하고, 학교에서 내 정보를 받을 때만 써요.'),
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium,
        ),
      ],
      children: [
        Text(keepWords('학교 계정을 한 번 더 확인할게요'), style: textTheme.headlineMedium),
        const SizedBox(height: AppSpace.s8),
        Text(keepWords('학교와 연결이 끊겼어요. 비밀번호를 넣으면 이어서 할 수 있어요.'), style: textTheme.bodyMedium),
        const SizedBox(height: AppSpace.s32),
        AppTextField(
          label: '포털 비밀번호',
          controller: _password,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.password],
          obscureText: true,
          onSubmitted: (_) => _submit(),
        ),
      ],
    );
  }
}
