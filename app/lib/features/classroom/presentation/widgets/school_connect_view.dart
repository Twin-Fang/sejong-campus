import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../auth/presentation/widgets/auth_layout.dart';
import '../../classroom_providers.dart';

/// 학교 접속이 끊겼을 때 비밀번호를 다시 받는 화면. 비밀번호를 저장하지 않아서 필요하다.
class SchoolConnectView extends ConsumerStatefulWidget {
  const SchoolConnectView({super.key, required this.onConnected});

  final VoidCallback onConnected;

  @override
  ConsumerState<SchoolConnectView> createState() => _SchoolConnectViewState();
}

class _SchoolConnectViewState extends ConsumerState<SchoolConnectView> {
  final _password = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    if (_password.text.isEmpty) return setState(() => _error = '포털 비밀번호를 입력해 주세요.');
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(classroomRepositoryProvider).connectSchool(_password.text);
      if (mounted) widget.onConnected();
    } catch (error) {
      if (!mounted) return;
      _password.clear();
      setState(() {
        _busy = false;
        _error = errorMessageOf(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final error = _error;
    return AuthLayout(
      footer: [
        AppButton(label: _busy ? '연결하고 있어요' : '연결하고 계속하기', onPressed: _busy ? null : _submit),
        Text(keepWords('비밀번호는 학생 확인에만 쓰고 저장하지 않아요.'), textAlign: TextAlign.center, style: textTheme.bodyMedium),
      ],
      children: [
        Text(keepWords('학교 계정을 한 번 더 확인할게요'), style: textTheme.headlineMedium),
        const SizedBox(height: AppSpace.s8),
        Text(keepWords('로그인한 지 시간이 지나 학교와 연결이 끊겼어요. 비밀번호를 넣으면 이어서 예약할 수 있어요.'), style: textTheme.bodyMedium),
        const SizedBox(height: AppSpace.s32),
        AppTextField(
          label: '포털 비밀번호',
          controller: _password,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.password],
          obscureText: true,
          onSubmitted: (_) => _submit(),
        ),
        if (error != null) ...[
          const SizedBox(height: AppSpace.s12),
          Semantics(
            liveRegion: true,
            child: Text(keepWords(error), style: textTheme.bodyLarge?.copyWith(color: context.colors.fgBrand)),
          ),
        ],
      ],
    );
  }
}
