import 'package:flutter/material.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';

/// 시간표의 새 이름을 받는다. 닫으면 null이다.
Future<String?> showNameSheet(BuildContext context, String name) =>
    showAppBottomSheet<String>(context, builder: (_) => _NameSheet(name));

class _NameSheet extends StatefulWidget {
  const _NameSheet(this.name);

  final String name;

  @override
  State<_NameSheet> createState() => _NameSheetState();
}

class _NameSheetState extends State<_NameSheet> {
  late final _name = TextEditingController(text: widget.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _name.text.trim();
    if (name.isNotEmpty) Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, 0, AppSpace.s20, AppSpace.s12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s20,
        children: [
          Text('이름 바꾸기', style: Theme.of(context).textTheme.titleLarge),
          AppTextField(
            label: '시간표 이름',
            controller: _name,
            maxLength: 20,
            autofocus: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
          ),
          ValueListenableBuilder(
            valueListenable: _name,
            builder: (_, value, _) => AppButton(label: '바꾸기', onPressed: value.text.trim().isEmpty ? null : _submit),
          ),
        ],
      ),
    );
  }
}
