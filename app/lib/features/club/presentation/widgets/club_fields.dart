import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../market/presentation/widgets/form_fields.dart' show LabeledField, WhenField;

const minOptions = 2;
const maxOptions = 10;

/// 여러 줄을 적는 칸.
class ClubTextArea extends StatelessWidget {
  const ClubTextArea({
    super.key,
    required this.label,
    required this.controller,
    required this.maxLength,
    required this.onChanged,
    this.hint,
    this.lines = 5,
  });

  final String label;
  final TextEditingController controller;
  final int maxLength;
  final ValueChanged<String> onChanged;
  final String? hint;
  final int lines;

  @override
  Widget build(BuildContext context) => AppTextField(
    label: label,
    hint: hint,
    controller: controller,
    maxLength: maxLength,
    minLines: lines,
    maxLines: lines * 2,
    keyboardType: TextInputType.multiline,
    onChanged: onChanged,
  );
}

/// 비워도 되는 때. 고른 뒤에는 뺄 수 있다.
class OptionalWhenField extends StatelessWidget {
  const OptionalWhenField({super.key, required this.label, required this.at, required this.onChanged});

  final String label;
  final DateTime? at;
  final ValueChanged<DateTime?> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      WhenField(label: label, at: at, onChanged: onChanged),
      if (at != null) AppLinkButton(label: '고른 때 빼기', onPressed: () => onChanged(null)),
    ],
  );
}

/// 보내기 전에 고쳐야 하는 것.
class ClubFieldError extends StatelessWidget {
  const ClubFieldError(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      text,
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: context.colors.fgCritical, fontWeight: AppFont.semibold),
    ),
  );
}

/// 지금은 바꿀 수 없는 칸을 흐리게 보인다.
class ClubLocked extends StatelessWidget {
  const ClubLocked({super.key, required this.locked, required this.child});

  final bool locked;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    ignoring: locked,
    child: ExcludeFocus(
      excluding: locked,
      child: Opacity(opacity: locked ? .5 : 1, child: child),
    ),
  );
}

/// 보기를 적는 칸들. 투표와 지원서의 고르는 질문이 함께 쓴다.
class OptionTexts {
  OptionTexts(List<String> texts) : fields = _fieldsOf(texts);

  static List<TextEditingController> _fieldsOf(List<String> texts) => [
    for (final text in texts.isEmpty ? List.filled(minOptions, '') : texts) TextEditingController(text: text),
  ];

  final List<TextEditingController> fields;

  List<String> get texts => [for (final field in fields) field.text.trim()];

  /// 모두 채웠고 서로 다른지.
  bool get isReady => texts.every((it) => it.isNotEmpty) && texts.toSet().length == texts.length;

  void dispose() {
    for (final field in fields) {
      field.dispose();
    }
  }
}

/// 보기 2개부터 10개까지.
class OptionsField extends StatelessWidget {
  const OptionsField({super.key, required this.options, required this.onChanged});

  final OptionTexts options;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final fields = options.fields;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s12,
      children: [
        for (final (index, field) in fields.indexed)
          LabeledField(
            key: ObjectKey(field),
            label: '보기 ${index + 1}',
            child: Row(
              spacing: AppSpace.s8,
              children: [
                Expanded(
                  child: Semantics(
                    label: '보기 ${index + 1}',
                    child: AppTextField(controller: field, maxLength: 50, onChanged: (_) => onChanged()),
                  ),
                ),
                if (fields.length > minOptions)
                  Semantics(
                    button: true,
                    label: '보기 ${index + 1} 지우기',
                    excludeSemantics: true,
                    onTap: () => _remove(field),
                    child: AppButton(label: '지우기', neutral: true, compact: true, onPressed: () => _remove(field)),
                  ),
              ],
            ),
          ),
        if (fields.length < maxOptions)
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              label: '보기 넣기',
              neutral: true,
              compact: true,
              onPressed: () {
                fields.add(TextEditingController());
                onChanged();
              },
            ),
          ),
      ],
    );
  }

  void _remove(TextEditingController field) {
    options.fields.remove(field);
    onChanged();
    // 칸이 화면에서 빠진 뒤에 버린다
    WidgetsBinding.instance.addPostFrameCallback((_) => field.dispose());
  }
}
