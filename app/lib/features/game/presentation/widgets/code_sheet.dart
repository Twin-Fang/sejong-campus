import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../community/presentation/community_labels.dart' show attempt;
import '../../domain/game_rules.dart';
import '../../game_providers.dart';
import '../game_labels.dart';
import 'game_sheet.dart';

/// 네 글자 코드로 방을 찾는다. 갈 화면의 주소를 돌려준다.
class CodeSheet extends ConsumerStatefulWidget {
  const CodeSheet({super.key});

  @override
  ConsumerState<CodeSheet> createState() => _CodeSheetState();
}

class _CodeSheetState extends ConsumerState<CodeSheet> {
  String _code = '';
  bool _busy = false;

  bool get _isReady => _code.trim().length == codeLength && !_busy;

  Future<void> _enter() async {
    if (!_isReady) return;
    setState(() => _busy = true);
    String? id;
    await attempt(context, () async => id = await ref.read(gameRepositoryProvider).findByCode(_code.trim()));
    if (!mounted) return;
    setState(() => _busy = false);
    if (id case final id?) Navigator.pop(context, roomPath(id));
  }

  @override
  Widget build(BuildContext context) => GameSheet(
    title: '방 코드로 들어가기',
    message: '방을 만든 사람의 화면에 코드가 있어요.',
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
