import 'package:flutter/material.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/profile.dart';
import 'department_picker.dart';

/// 직접 적는 값 하나를 묻는 폼: 칩(있으면), 입력 칸, 까닭 줄. 첫 설정과 내 정보가 같이 쓴다.
///
/// 칸과 버튼을 어디에 둘지는 [builder]가 정한다. ready는 값이 있고 칩도 골랐다는 뜻이다.
/// ready가 아니어도 submit을 부를 수 있고, 그러면 까닭을 알려 준다.
class ProfileForm extends StatefulWidget {
  const ProfileForm({
    super.key,
    required this.field,
    required this.onSave,
    required this.builder,
    this.initial,
    this.major,
  });

  final ProfileField field;
  final ProfileEntry? initial;

  /// 주전공. 알면 복수전공·부전공으로 고르지 못하게 막는다.
  final String? major;
  final ValueChanged<ProfileEntry> onSave;
  final Widget Function(BuildContext context, Widget fields, bool ready, VoidCallback submit) builder;

  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm> {
  late final _value = TextEditingController(text: widget.initial?.value);
  late String _kind = widget.initial?.kind ?? '';
  String? _error;

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  void _changed() => setState(() => _error = null);

  void _submit() {
    final entry = ProfileEntry(_value.text.trim(), _kind);
    final error = checkProfileEntry(widget.field, entry, major: widget.major);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    widget.onSave(entry);
  }

  @override
  Widget build(BuildContext context) {
    final field = widget.field;
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final hint = field.hint;
    final error = _error;
    final fields = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s12,
      children: [
        if (field.kinds.isNotEmpty)
          Wrap(
            spacing: AppSpace.s8,
            runSpacing: AppSpace.s8,
            children: [
              for (final kind in field.kinds)
                AppChip(
                  label: kind,
                  selected: kind == _kind,
                  onTap: () {
                    _kind = kind;
                    _changed();
                  },
                ),
            ],
          ),
        if (field == ProfileField.secondMajor)
          DepartmentPicker(controller: _value, hint: field.placeholder, onChanged: _changed)
        else
          AppTextField(
            controller: _value,
            hint: field.placeholder,
            keyboardType: TextInputType.numberWithOptions(decimal: field == ProfileField.gpa),
            textInputAction: TextInputAction.done,
            maxLength: 40,
            autofocus: true,
            onChanged: (_) => _changed(),
            onSubmitted: (_) => _submit(),
          ),
        if (hint != null) Text(hint, style: textTheme.bodyMedium?.copyWith(color: colors.fgSubtle)),
        if (error != null)
          Semantics(
            liveRegion: true,
            child: Text(error, style: textTheme.bodyLarge?.copyWith(color: colors.fgBrand)),
          ),
      ],
    );
    final ready = _value.text.trim().isNotEmpty && (field.kinds.isEmpty || _kind.isNotEmpty);
    return widget.builder(context, fields, ready, _submit);
  }
}
