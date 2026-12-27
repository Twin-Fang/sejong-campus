import 'package:flutter/material.dart';

import '../../../../core/search_text.dart';
import '../../../../core/theme/app_font.dart';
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

/// 권한을 정한다. 부회장은 운영진까지만 정할 수 있다. 고른 권한으로 닫힌다.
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

  @override
  Widget build(BuildContext context) {
    final before = widget.person.grade;
    return ClubSheet(
      title: widget.person.name,
      actionLabel: before == null ? '운영진으로 정하기' : '저장하기',
      onAction: _grade == before ? null : () => Navigator.pop(context, _grade),
      children: [
        Text('무엇을 맡겨요?', style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: AppFont.semibold)),
        for (final grade in [if (widget.mine == ClubGrade.president) ClubGrade.vicePresident, ClubGrade.staff])
          ClubChoice(
            label: grade.label,
            about: grade.about,
            selected: grade == _grade,
            onTap: () => setState(() => _grade = grade),
          ),
      ],
    );
  }
}
