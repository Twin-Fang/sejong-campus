import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../auth_providers.dart';
import '../../domain/entities/signup_draft.dart';

/// 학번과 비밀번호를 적는 판. 자판이 올라와도 단추는 늘 보인다.
class LoginSheet extends ConsumerStatefulWidget {
  const LoginSheet({super.key, required this.onLoggedIn});

  /// 처음 온 학생이면 첫 설정에 쓸 값이 있다. 기다리다 판을 닫았어도 부른다.
  final ValueChanged<SignupDraft?> onLoggedIn;

  @override
  ConsumerState<LoginSheet> createState() => _LoginSheetState();
}

class _LoginSheetState extends ConsumerState<LoginSheet> {
  final _studentId = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _studentId.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    // 자판이 안내 문구를 가리지 않게 먼저 닫는다
    FocusScope.of(context).unfocus();
    final studentId = _studentId.text.trim();
    if (!RegExp(r'^\d{8}$').hasMatch(studentId)) return _fail('학번 8자리를 확인해 주세요.');
    if (_password.text.isEmpty) return _fail('포털 비밀번호를 입력해 주세요.');
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final draft = await ref.read(authRepositoryProvider).login(studentId, _password.text);
      if (mounted) Navigator.pop(context);
      widget.onLoggedIn(draft);
    } catch (error) {
      if (!mounted) return;
      _fail(errorMessageOf(error));
      _password.clear();
    }
  }

  void _fail(String message) {
    AppHaptics.error();
    setState(() {
      _busy = false;
      _error = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final error = _error;
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('로그인', style: textTheme.headlineMedium),
                  const SizedBox(height: AppSpace.s8),
                  Text(keepWords('세종대 포털 계정으로 로그인해요.'), style: textTheme.bodyMedium),
                  const SizedBox(height: AppSpace.s20),
                  AppTextField(
                    label: '학번',
                    hint: '학번 8자리',
                    controller: _studentId,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.username],
                    maxLength: 8,
                  ),
                  const SizedBox(height: AppSpace.s16),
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
                      child: Text(error, style: textTheme.bodyLarge?.copyWith(color: context.colors.fgBrand)),
                    ),
                  ],
                  const SizedBox(height: AppSpace.s12),
                  Text(keepWords('비밀번호는 학생 확인에만 쓰고 저장하지 않아요.'), style: textTheme.bodyMedium),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s16),
          AppButton(label: _busy ? '로그인하고 있어요' : '로그인하기', onPressed: _busy ? null : _submit),
        ],
      ),
    );
  }
}
