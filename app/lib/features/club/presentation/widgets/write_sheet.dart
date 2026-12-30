import 'package:flutter/material.dart';

import '../../../../core/widgets/app_bottom_sheet.dart';
import 'club_fields.dart';
import 'club_sheet.dart';

/// 한마디를 적어 보내기 전에 묻는다. 보내면 적은 글을, 닫으면 null을 돌려준다.
Future<String?> showWriteSheet(
  BuildContext context, {
  required String title,
  required String about,
  required String field,
  required String actionLabel,
  required int maxLength,
  String? hint,
  bool optional = false,
}) => showAppBottomSheet<String>(
  context,
  builder: (context) => _WriteSheet(
    title: title,
    about: about,
    field: field,
    actionLabel: actionLabel,
    maxLength: maxLength,
    hint: hint,
    optional: optional,
  ),
);

class _WriteSheet extends StatefulWidget {
  const _WriteSheet({
    required this.title,
    required this.about,
    required this.field,
    required this.actionLabel,
    required this.maxLength,
    required this.hint,
    required this.optional,
  });

  final String title;
  final String about;
  final String field;
  final String actionLabel;
  final int maxLength;
  final String? hint;
  final bool optional;

  @override
  State<_WriteSheet> createState() => _WriteSheetState();
}

class _WriteSheetState extends State<_WriteSheet> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = _text.text.trim();
    return ClubSheet(
      title: widget.title,
      about: widget.about,
      actionLabel: widget.actionLabel,
      onAction: text.isEmpty && !widget.optional ? null : () => Navigator.pop(context, text),
      children: [
        ClubTextArea(
          label: widget.field,
          hint: widget.hint,
          controller: _text,
          maxLength: widget.maxLength,
          lines: 3,
          onChanged: (_) => setState(() {}),
        ),
      ],
    );
  }
}
