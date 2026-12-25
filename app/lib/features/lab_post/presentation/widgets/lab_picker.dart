import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/section_failed.dart';
import '../../../campus_guide/domain/entities/professor.dart';
import '../../../campus_guide/presentation/providers/campus_guide_data_providers.dart';
import '../../../me/presentation/widgets/detail_layout.dart';

const _most = 6;
final _spaces = RegExp(r'\s+');

/// 고른 연구실. 교수가 목록에서 빠진 글을 고치는 중이면 [id]가 null이다.
typedef PickedLab = ({String? id, String name, List<String> departments});

/// 교수 이름이나 학과로 찾아 연구실 하나를 고른다.
class LabPicker extends ConsumerStatefulWidget {
  const LabPicker({super.key, required this.picked, required this.onPick, required this.onClear});

  final PickedLab? picked;
  final ValueChanged<Professor> onPick;
  final VoidCallback onClear;

  @override
  ConsumerState<LabPicker> createState() => _LabPickerState();
}

class _LabPickerState extends ConsumerState<LabPicker> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  bool _matches(Professor one) {
    final text = '${one.name} ${one.departments.join(' ')}'.toLowerCase();
    return _input.text.trim().toLowerCase().split(_spaces).every(text.contains);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    // 고른 뒤에 "다시 고르기"를 눌러도 다시 받지 않게 늘 지켜본다
    final professors = ref.watch(professorsProvider);
    if (widget.picked case final picked?) {
      return Row(
        spacing: AppSpace.s12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('연구실', style: textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold)),
                const SizedBox(height: AppSpace.s8),
                Text('${picked.name} 교수', style: textTheme.titleLarge),
                Text(picked.departments.join(', '), style: textTheme.bodyMedium),
              ],
            ),
          ),
          AppLinkButton(
            label: '다시 고르기',
            onPressed: () {
              _input.clear();
              widget.onClear();
            },
          ),
        ],
      );
    }
    if (professors.hasError && !professors.isLoading) {
      return SectionFailed(
        '연구실을 불러오지 못했어요. ${errorMessageOf(professors.error!)}',
        onRetry: () => ref.invalidate(professorsProvider),
      );
    }
    final all = professors.value;
    final found = _input.text.trim().isEmpty || all == null ? const <Professor>[] : all.where(_matches).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          label: '연구실',
          hint: '교수 이름이나 학과로 찾아보세요',
          controller: _input,
          maxLength: 40,
          textInputAction: TextInputAction.search,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpace.s8),
        for (final one in found.take(_most))
          InkWell(
            onTap: () {
              FocusScope.of(context).unfocus();
              widget.onPick(one);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${one.name} ${one.position}', style: textTheme.bodyLarge),
                  Text(one.departments.join(', '), style: textTheme.bodyMedium),
                ],
              ),
            ),
          ),
        if (found.length > _most)
          MutedText('${found.length}명을 찾았어요. 이름을 더 적으면 좁혀져요.')
        else if (found.isEmpty && all != null && _input.text.trim().isNotEmpty)
          const MutedText('맞는 연구실을 찾지 못했어요. 다른 낱말로 찾아보세요.'),
      ],
    );
  }
}
