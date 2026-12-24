import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/message_view.dart';
import '../../../../core/widgets/skeleton.dart';
import '../../../classroom/presentation/widgets/slot_picker.dart';
import '../../../me/presentation/widgets/detail_layout.dart';
import '../../domain/entities/professor.dart';
import '../providers/campus_guide_data_providers.dart';

final _spaces = RegExp(r'\s+');

/// 띄어 쓴 낱말이 이름이나 연구분야에 모두 들어 있는지 본다.
bool _matches(Professor professor, String query) {
  final text = '${professor.name} ${professor.researchField}'.toLowerCase();
  return query.toLowerCase().trim().split(_spaces).every(text.contains);
}

/// 연구실 찾기.
class LabsPage extends ConsumerStatefulWidget {
  const LabsPage({super.key});

  @override
  ConsumerState<LabsPage> createState() => _LabsPageState();
}

class _LabsPageState extends ConsumerState<LabsPage> {
  final _query = TextEditingController();
  String _department = '';

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final professors = ref.watch(professorsProvider);
    return BackScaffold(
      title: '연구실 찾기',
      body: switch (professors) {
        AsyncValue(value: final rows?) => _body(rows),
        AsyncValue(isLoading: true) => const SkeletonList(
          header: [SkeletonFilter()],
          row: SkeletonRow(lines: [.35, .5, .8]),
        ),
        AsyncValue(:final error?) => MessageView.error(
          error,
          title: '연구실을 불러오지 못했어요',
          onRetry: () => ref.invalidate(professorsProvider),
        ),
        _ => const SizedBox.shrink(),
      },
    );
  }

  Widget _body(List<Professor> rows) {
    final departments = {for (final p in rows) ...p.departments}.toList()..sort();
    final found = [
      for (final p in rows)
        if ((_department.isEmpty || p.departments.contains(_department)) && _matches(p, _query.text)) p,
    ];
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s8, AppSpace.s20, AppSpace.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s16,
        children: [
          const MutedText('학과 교수진 페이지에 올라온 정보를 모았어요.'),
          // 학과가 많아 목록이 스크롤되는데, 기본 펼침 목록은 스크롤바를 늘 보인다
          ScrollbarTheme(
            data: const ScrollbarThemeData(thickness: WidgetStatePropertyAll(0)),
            child: SelectField(
              label: '학과',
              value: _department,
              items: {'': '모든 학과', for (final name in departments) name: name},
              onChanged: (name) => setState(() => _department = name),
            ),
          ),
          AppTextField(
            label: '연구분야나 교수 이름',
            hint: '예: 인공지능',
            controller: _query,
            maxLength: 40,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
          ),
          if (rows.isEmpty)
            const MutedText('연구실 정보를 모으고 있어요. 나중에 다시 열어 주세요.')
          else if (found.isEmpty)
            const MutedText('맞는 연구실을 찾지 못했어요. 다른 낱말로 찾거나 학과를 바꿔 보세요.')
          else
            Text('교수 ${found.length}명을 찾았어요', style: Theme.of(context).textTheme.titleLarge),
        ],
      ),
    );
    return Column(
      children: [
        Expanded(
          child: ListView.separated(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.only(bottom: AppSpace.s32),
            itemCount: found.length + 1,
            separatorBuilder: (_, _) => const Divider(indent: AppSpace.s20, endIndent: AppSpace.s20),
            itemBuilder: (_, index) => index == 0 ? header : _ProfessorRow(found[index - 1]),
          ),
        ),
        if (rows.isNotEmpty && found.isEmpty)
          Padding(
            padding: const EdgeInsets.all(AppSpace.s20),
            child: AppButton(
              label: '모든 연구실 보기',
              onPressed: () => setState(() {
                _department = '';
                _query.clear();
              }),
            ),
          ),
      ],
    );
  }
}

class _ProfessorRow extends StatelessWidget {
  const _ProfessorRow(this.professor);

  final Professor professor;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => context.push('/graduate/labs/${Uri.encodeComponent(professor.id)}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s20, vertical: AppSpace.s14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s2,
          children: [
            Text('${professor.name} ${professor.position}', style: textTheme.titleLarge),
            Text(professor.departments.join(', '), style: textTheme.bodyMedium),
            if (professor.researchField.isNotEmpty)
              Text(keepWords(professor.researchField), style: textTheme.bodyLarge),
          ],
        ),
      ),
    );
  }
}
