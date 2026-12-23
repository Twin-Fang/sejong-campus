import 'package:flutter/material.dart';

import '../../../../core/theme/app_haptics.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/departments.dart';

const _listRoom = 200.0; // 자판이 떠도 칸 아래 학과 목록이 보이는 높이

/// 학과 고르기. 적으면 아래에 맞는 학과가 뜨고 눌러서 고른다. 목록에 있는 이름인지는 부르는 쪽이 본다.
class DepartmentPicker extends StatelessWidget {
  const DepartmentPicker({super.key, required this.controller, required this.hint, required this.onChanged});

  final TextEditingController controller;
  final String hint;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;
    final query = controller.text;
    // 이미 고른 이름이면 목록을 다시 띄우지 않는다
    final exact = isDepartment(query);
    final hits = exact ? const <({String college, String name})>[] : findDepartments(query);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          controller: controller,
          hint: hint,
          maxLength: 40,
          autofocus: true,
          // 자판이 떠 있어도 아래에 뜨는 학과 목록이 보이게 칸을 위로 올린다
          scrollPadding: const EdgeInsets.only(bottom: _listRoom),
          onChanged: (_) => onChanged(),
        ),
        for (final department in hits)
          InkWell(
            borderRadius: BorderRadius.circular(AppRadius.r2),
            onTap: () {
              AppHaptics.select();
              controller.text = department.name;
              onChanged();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s12, vertical: AppSpace.s10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(department.name, style: textTheme.bodyLarge),
                  Text(department.college, style: textTheme.bodyMedium?.copyWith(color: colors.fgSubtle)),
                ],
              ),
            ),
          ),
        if (!exact && hits.isEmpty && query.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpace.s10),
            child: Text('맞는 학과를 찾지 못했어요. 이름을 다시 확인해 주세요.', style: textTheme.bodyMedium),
          ),
      ],
    );
  }
}
