import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/search_text.dart';
import '../../../../core/theme/app_motion.dart';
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

/// 연구실 찾기. 글자가 맞는 교수를 바로 보이고, 뜻이 비슷한 교수는 서버에 물어 아래에 더한다.
class LabsPage extends ConsumerStatefulWidget {
  const LabsPage({super.key});

  @override
  ConsumerState<LabsPage> createState() => _LabsPageState();
}

class _LabsPageState extends ConsumerState<LabsPage> {
  final _query = TextEditingController();
  String _department = '';
  // 뜻이 비슷한 교수를 서버에 물은 검색어
  String _asked = '';
  Timer? _typing;

  // 다 적을 때까지 잠깐 기다렸다가 묻는다
  void _onTyped(String value) {
    _typing?.cancel();
    _typing = Timer(AppMotion.normal, () => setState(() => _asked = value.trim()));
    setState(() {});
  }

  @override
  void dispose() {
    _typing?.cancel();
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
    final inDepartment = [
      for (final p in rows)
        if (_department.isEmpty || p.departments.contains(_department)) p,
    ];
    final query = _query.text.trim();
    final matches = searchMatcher(query);
    final found = [
      for (final p in inDepartment)
        if (matches([p.name, p.researchField])) p,
    ];
    final similar = _asked.isEmpty ? null : ref.watch(similarProfessorIdsProvider(_asked));
    final waiting = query.isNotEmpty && (query != _asked || similar!.isLoading);
    // 받지 못해도 글자로 찾은 결과가 있어 알리지 않는다
    final ids = query.isEmpty || waiting ? const <String>[] : similar!.value ?? const <String>[];
    final close = [
      for (final id in ids)
        for (final p in inDepartment)
          if (p.id == id && !found.contains(p)) p,
    ];
    final nothing = rows.isNotEmpty && found.isEmpty && close.isEmpty && !waiting;
    final textTheme = Theme.of(context).textTheme;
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
            onChanged: _onTyped,
          ),
          if (rows.isEmpty)
            const MutedText('연구실 정보를 모으고 있어요. 나중에 다시 열어 주세요.')
          else if (found.isNotEmpty)
            Text('교수 ${found.length}명을 찾았어요', style: textTheme.titleLarge)
          else if (close.isNotEmpty)
            Text('대신 연구분야가 비슷한 교수 ${close.length}명을 찾았어요', style: textTheme.titleLarge)
          else if (waiting)
            const MutedText('찾고 있어요')
          else
            const MutedText('맞는 연구실을 찾지 못했어요. 다른 낱말로 찾거나 학과를 바꿔 보세요.'),
        ],
      ),
    );
    final items = [
      header,
      for (final p in found) _ProfessorRow(p),
      if (found.isNotEmpty && close.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpace.s20, AppSpace.s28, AppSpace.s20, AppSpace.s8),
          child: Text('연구분야가 비슷한 교수도 ${close.length}명 있어요', style: textTheme.titleLarge),
        ),
      for (final p in close) _ProfessorRow(p),
    ];
    return Column(
      children: [
        Expanded(
          child: ListView.separated(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.only(bottom: AppSpace.s32),
            itemCount: items.length,
            separatorBuilder: (_, _) => const Divider(indent: AppSpace.s20, endIndent: AppSpace.s20),
            itemBuilder: (_, index) => items[index],
          ),
        ),
        if (nothing)
          Padding(
            padding: const EdgeInsets.all(AppSpace.s20),
            child: AppButton(
              label: '모든 연구실 보기',
              onPressed: () => setState(() {
                _department = '';
                _query.clear();
                _asked = '';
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
