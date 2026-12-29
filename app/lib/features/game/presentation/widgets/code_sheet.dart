import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../community/presentation/community_labels.dart' show attempt;
import '../../domain/game_rules.dart';
import 'game_sheet.dart';

/// 네 글자 코드로 방을 찾는다. 갈 화면의 주소를 돌려준다. 미니게임과 퀴즈가 같이 쓴다.
class CodeSheet extends StatefulWidget {
  const CodeSheet({super.key, required this.title, required this.message, required this.find});

  final String title;
  final String message;

  /// 코드로 방의 주소를 찾는다.
  final Future<String> Function(String code) find;

  @override
  State<CodeSheet> createState() => _CodeSheetState();
}

class _CodeSheetState extends State<CodeSheet> {
  String _code = '';
  bool _busy = false;

  bool get _isReady => _code.trim().length == codeLength && !_busy;

  Future<void> _enter() async {
    if (!_isReady) return;
    setState(() => _busy = true);
    String? path;
    await attempt(context, () async => path = await widget.find(_code.trim()));
    if (!mounted) return;
    setState(() => _busy = false);
    if (path case final path?) Navigator.pop(context, path);
  }

  @override
  Widget build(BuildContext context) => GameSheet(
    title: widget.title,
    message: widget.message,
    footer: [
      AppButton(label: '들어가기', onPressed: _isReady ? _enter : null),
      Center(
        child: AppLinkButton(label: 'QR 찍기', arrow: true, onPressed: () => Navigator.pop(context, '/friends/scan')),
      ),
    ],
    children: [
      AppTextField(
        label: '네 글자 코드',
        hint: '예: MN4K',
        maxLength: codeLength,
        autofocus: true,
        keyboardType: TextInputType.visiblePassword,
        textInputAction: TextInputAction.go,
        inputFormatters: [_UpperCase()],
        onChanged: (code) => setState(() => _code = code),
        onSubmitted: (_) => _enter(),
      ),
    ],
  );
}

class _UpperCase extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue next) =>
      next.copyWith(text: next.text.toUpperCase());
}
