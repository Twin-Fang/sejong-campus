import 'package:flutter/material.dart';

import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../../friend/presentation/friend_labels.dart' show searchPath;

/// 받아 둔 목록을 거르는 검색 칸.
class ClubSearchField extends StatelessWidget {
  const ClubSearchField({super.key, required this.hint, required this.controller, required this.onChanged});

  final String hint;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => AppTextField(
    hint: hint,
    controller: controller,
    textInputAction: TextInputAction.search,
    prefixIcon: const Center(widthFactor: 1, child: LineIcon(searchPath, size: 22)),
    onChanged: onChanged,
  );
}
