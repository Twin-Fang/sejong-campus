import 'package:flutter/material.dart';

import '../../../../core/search_text.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../domain/entities/club.dart';
import 'club_parts.dart';
import 'club_search_field.dart';
import 'club_sheet.dart';

/// 운영진으로 정할 부원을 찾는다. 고른 사람으로 닫힌다.
class ManagerPickSheet extends StatefulWidget {
  const ManagerPickSheet({super.key, required this.people});

  final List<ClubPerson> people;

  @override
  State<ManagerPickSheet> createState() => _ManagerPickSheetState();
}

class _ManagerPickSheetState extends State<ManagerPickSheet> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final matches = searchMatcher(_query.text);
    final shown = widget.people.where((it) => matches([it.name, it.studentId ?? '']));
    return ClubSheet(
      title: '누구를 운영진으로 정할까요?',
      children: [
        ClubSearchField(hint: '이름이나 학번', controller: _query, onChanged: (_) => setState(() {})),
        if (shown.isEmpty)
          ClubNote(widget.people.isEmpty ? '부원을 먼저 넣으면 운영진으로 정할 수 있어요.' : '맞는 부원을 찾지 못했어요. 다른 낱말로 검색해 보세요.'),
        for (final person in shown)
          ClubTapRow(title: person.name, about: person.studentId ?? '', onTap: () => Navigator.pop(context, person)),
      ],
    );
  }
}

/// 권한과 직책을 정한다. 부회장은 운영진까지만 정할 수 있다.
class ManagerGradeSheet extends StatefulWidget {
  const ManagerGradeSheet({super.key, required this.person, required this.mine});

  final ClubPerson person;

  /// 정하는 사람의 권한.
  final ClubGrade mine;

  @override
  State<ManagerGradeSheet> createState() => _ManagerGradeSheetState();
}

class _ManagerGradeSheetState extends State<ManagerGradeSheet> {
  late ClubGrade _grade = widget.person.grade ?? ClubGrade.staff;
  // 권한 이름과 같은 직책은 따로 적은 것이 아니다
  late final _role = TextEditingController(
    text: widget.person.role == widget.person.grade?.label ? '' : widget.person.role,
  );

  @override
  void dispose() {
    _role.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final person = widget.person;
    final grades = person.grade == ClubGrade.president
        ? const [ClubGrade.president]
        : widget.mine == ClubGrade.president
        ? const [ClubGrade.vicePresident, ClubGrade.staff]
        : const [ClubGrade.staff];
    return ClubSheet(
      title: person.name,
      actionLabel: person.grade == null ? '운영진으로 정하기' : '저장하기',
      onAction: () {
        final role = _role.text.trim();
        Navigator.pop(context, (grade: _grade, role: role.isEmpty ? _grade.label : role));
      },
      children: [
        Text('무엇을 맡겨요?', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold)),
        for (final grade in grades)
          ClubChoice(
            label: grade.label,
            about: grade.about,
            selected: grade == _grade,
            onTap: () => setState(() => _grade = grade),
          ),
        const SizedBox(height: AppSpace.s16),
        AppTextField(label: '직책 이름 (없어도 돼요)', hint: '총무', controller: _role, maxLength: 20),
      ],
    );
  }
}
