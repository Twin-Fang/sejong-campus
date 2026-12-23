import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../router/locations.dart';
import '../../auth_providers.dart';
import '../leave_auth.dart';
import '../widgets/auth_layout.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key, this.from});

  /// 로그인한 뒤에 갈 화면. 없으면 보던 화면으로 돌아간다.
  final String? from;

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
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
    if (!RegExp(r'^\d{8}$').hasMatch(studentId)) return setState(() => _error = '학번 8자리를 확인해 주세요.');
    if (_password.text.isEmpty) return setState(() => _error = '포털 비밀번호를 입력해 주세요.');
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final draft = await ref.read(authRepositoryProvider).login(studentId, _password.text);
      if (!mounted) return;
      if (draft == null) return leaveAuth(context, widget.from);
      context.pushReplacement(onboardingLocation(widget.from), extra: draft);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = errorMessageOf(error);
      });
      _password.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final error = _error;
    return BackScaffold(
      body: AuthLayout(
        footer: [
          AppButton(label: _busy ? '로그인하고 있어요' : '로그인하기', onPressed: _busy ? null : _submit),
          Text('비밀번호는 학생 확인에만 쓰고 저장하지 않아요.', textAlign: TextAlign.center, style: textTheme.bodyMedium),
        ],
        children: [
          Text('로그인', style: textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text('세종대 포털 계정으로 로그인해요.', style: textTheme.bodyMedium),
          const SizedBox(height: 32),
          AppTextField(
            label: '학번',
            hint: '학번 8자리',
            controller: _studentId,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.username],
            maxLength: 8,
          ),
          const SizedBox(height: 16),
          AppTextField(
            label: '포털 비밀번호',
            controller: _password,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.password],
            obscureText: true,
            onSubmitted: (_) => _submit(),
          ),
          if (error != null) ...[
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Text(error, style: textTheme.bodyLarge?.copyWith(color: colors.fgBrand)),
            ),
          ],
        ],
      ),
    );
  }
}
