import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../club_providers.dart';
import '../../domain/entities/club.dart';
import '../../domain/repositories/club_office_repository.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_member_view.dart';
import '../widgets/club_parts.dart';
import '../widgets/manager_sheets.dart';

/// 회장, 부회장, 운영진. 회장은 모두를, 부회장은 운영진만 정하고 뺀다.
class ClubManagersPage extends ConsumerStatefulWidget {
  const ClubManagersPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<ClubManagersPage> createState() => _ClubManagersPageState();
}

class _ClubManagersPageState extends ConsumerState<ClubManagersPage> with OneRequest {
  ClubOfficeRepository get _repository => ref.read(clubOfficeRepositoryProvider);

  Future<void> _act(Future<void> Function() action, String done) async {
    if (!await send(action) || !mounted) return;
    showNotice(context, done);
    refreshPeople(ref, widget.id);
  }

  Future<bool> _ask(String title, String message, String label) =>
      showConfirmDialog(context, title: title, message: message, confirmLabel: label);

  Future<void> _change(ClubPerson person, ClubGrade mine) async {
    final picked = await showAppBottomSheet<({ClubGrade grade, String role})>(
      context,
      builder: (_) => ManagerGradeSheet(person: person, mine: mine),
    );
    if (picked == null || !mounted) return;
    await _act(
      () => _repository.changeManager(widget.id, person.id, picked.grade, picked.role),
      person.grade == null ? '운영진으로 정했어요' : '저장했어요',
    );
  }

  Future<void> _pick(List<ClubPerson> people, ClubGrade mine) async {
    final person = await showAppBottomSheet<ClubPerson>(context, builder: (_) => ManagerPickSheet(people: people));
    if (person != null && mounted) await _change(person, mine);
  }

  Future<void> _handOver(ClubPerson person) async {
    if (await _ask('${person.name} 님에게 회장을 넘길까요?', '넘기면 나는 운영진이 돼요. 다시 맡으려면 새 회장이 넘겨 줘야 해요.', '넘기기')) {
      await _act(
        () => _repository.changeManager(widget.id, person.id, ClubGrade.president, ClubGrade.president.label),
        '회장을 넘겼어요',
      );
    }
  }

  Future<void> _remove(ClubPerson person) async {
    if (await _ask('${person.name} 님을 운영진에서 뺄까요?', '부원이면 부원으로 남아요. 부원이 아니면 동아리에서 나가요.', '빼기')) {
      await _act(() => _repository.removeManager(widget.id, person.id), '운영진에서 뺐어요');
    }
  }

  Future<void> _resign() async {
    if (!await _ask('운영진을 그만둘까요?', '부원이면 부원으로 남아요. 부원이 아니면 동아리에서 나가요.', '그만두기')) return;
    if (!await send(() => _repository.resign(widget.id)) || !mounted) return;
    showNotice(context, '운영진을 그만뒀어요');
    refreshPeople(ref, widget.id);
    // 뒤에 쌓인 운영진 화면은 이제 볼 수 없다
    context.go('/clubs/mine');
  }

  @override
  Widget build(BuildContext context) =>
      ClubMemberView(title: '운영진', what: '운영진을', provider: clubMembersProvider(widget.id), builder: _content);

  List<Widget> _content(ClubMembers people, MyClubs clubs) {
    final mine = clubs.gradeIn(widget.id);
    if (mine == null) return const [ClubNote('운영진만 볼 수 있어요.')];
    final isPresident = mine == ClubGrade.president;
    return [
      for (final person in people.managers) ...[
        ClubTapRow(
          title: person.name,
          about: [
            person.grade!.label,
            if (person.role != person.grade!.label) ?person.role,
            ?person.studentId,
            if (person.mine) '나',
          ].join(' · '),
          lead: AvatarImage(person.avatar, size: 40),
          onTap: null,
        ),
        if (isPresident || mine == ClubGrade.vicePresident && person.grade == ClubGrade.staff)
          ClubButtons([
            (person.mine || !isPresident ? '직책 바꾸기' : '권한 바꾸기', isBusy ? null : () => _change(person, mine)),
            if (!person.mine) ...[
              if (isPresident) ('회장 넘기기', isBusy ? null : () => _handOver(person)),
              ('빼기', isBusy ? null : () => _remove(person)),
            ],
          ]),
      ],
      const SizedBox(height: AppSpace.s20),
      ClubButtons([
        if (mine != ClubGrade.staff)
          (
            '운영진 정하기',
            isBusy
                ? null
                : () => _pick([
                    // 운영진이면서 부원인 사람은 양쪽에 모두 있고, 줄은 달라도 학번이 같다
                    for (final member in people.members)
                      if (!people.managers.any((it) => it.studentId == member.studentId)) member,
                  ], mine),
          ),
        if (!isPresident) ('운영진 그만두기', isBusy ? null : _resign),
      ]),
      if (isPresident) const ClubNote('회장을 넘기면 운영진을 그만둘 수 있어요.'),
    ];
  }
}
