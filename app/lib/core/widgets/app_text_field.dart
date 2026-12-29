import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_font.dart';
import '../theme/app_space.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';

/// 이름표가 위에 붙은 입력 칸. [label]이 없으면 칸만 그린다.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    this.label,
    this.hint,
    this.controller,
    this.focusNode,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.inputFormatters,
    this.prefixIcon,
    this.suffixIcon,
    this.maxLength,
    this.minLines,
    this.maxLines = 1,
    this.obscureText = false,
    this.autofocus = false,
    this.scrollPadding = const EdgeInsets.all(AppSpace.s20),
    this.onChanged,
    this.onSubmitted,
  });

  final String? label;
  final String? hint;
  final TextEditingController? controller;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final List<TextInputFormatter>? inputFormatters;

  /// 칸 안의 왼쪽과 오른쪽에 놓는 그림, 단위, 버튼.
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final int? maxLength;
  final int? minLines;
  final int? maxLines;
  final bool obscureText;
  final bool autofocus;
  final EdgeInsets scrollPadding;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.r3), borderSide: BorderSide.none);
    final field = TextField(
      controller: controller,
      focusNode: focusNode,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      inputFormatters: inputFormatters,
      maxLength: maxLength,
      minLines: minLines,
      maxLines: maxLines,
      obscureText: obscureText,
      autofocus: autofocus,
      scrollPadding: scrollPadding,
      autocorrect: false,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      style: textTheme.titleLarge,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: textTheme.bodyLarge?.copyWith(color: colors.fgSubtle, fontWeight: AppFont.regular),
        counterText: '',
        prefixIcon: prefixIcon,
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: colors.bgNeutralWeak,
        contentPadding: const EdgeInsets.symmetric(horizontal: AppSpace.s16, vertical: AppSpace.s14),
        enabledBorder: border,
        focusedBorder: border.copyWith(borderSide: BorderSide(color: colors.fgNeutral, width: 2)),
      ),
    );
    final label = this.label;
    if (label == null) return field;
    // 화면 낭독기가 이름표를 입력 칸의 이름으로 읽게 묶는다
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s8,
        children: [
          Text(label, style: textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold)),
          field,
        ],
      ),
    );
  }
}
