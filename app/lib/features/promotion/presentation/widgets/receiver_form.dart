import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/promotion.dart';

/// 실물 경품을 받을 곳을 적는다. 서버에 저장한 값은 다시 보여 주지 않아 늘 빈 칸에서 시작한다.
class ReceiverForm extends StatefulWidget {
  const ReceiverForm({super.key, required this.onTyping, required this.onSave});

  /// 적어 둔 것이 있는지. 나가기 전에 묻는 데 쓴다.
  final ValueChanged<bool> onTyping;
  final Future<void> Function(PrizeReceiver receiver) onSave;

  @override
  State<ReceiverForm> createState() => _ReceiverFormState();
}

class _ReceiverFormState extends State<ReceiverForm> {
  final _name = TextEditingController(), _phone = TextEditingController(), _address = TextEditingController();
  late final _fields = Listenable.merge([_name, _phone, _address]);
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _fields.addListener(() => widget.onTyping([_name, _phone, _address].any((it) => it.text.isNotEmpty)));
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  bool get _isFilled => [_name, _phone, _address].every((it) => it.text.trim().isNotEmpty);

  Future<void> _save() async {
    if (_busy || !_isFilled) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    await widget.onSave((name: _name.text.trim(), phone: _phone.text.trim(), address: _address.text.trim()));
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s16,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(header: true, child: Text('어디로 보낼까요?', style: textTheme.titleLarge)),
              Text(keepWords('경품을 보내는 데만 쓰고, 보낸 뒤 바로 지워요.'), style: textTheme.bodyMedium),
            ],
          ),
          AppTextField(
            label: '받는 사람',
            controller: _name,
            maxLength: 20,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.name],
          ),
          AppTextField(
            label: '연락처',
            hint: '010-0000-0000',
            controller: _phone,
            maxLength: 13,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.telephoneNumber],
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[0-9-]'))],
          ),
          AppTextField(
            label: '주소',
            hint: '받을 주소를 적어 주세요',
            controller: _address,
            maxLength: 100,
            minLines: 1,
            maxLines: 3,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.fullStreetAddress],
            onSubmitted: (_) => _save(),
          ),
          ListenableBuilder(
            listenable: _fields,
            builder: (_, _) => AppButton(label: '이곳으로 받기', onPressed: _busy || !_isFilled ? null : _save),
          ),
        ],
      ),
    );
  }
}
