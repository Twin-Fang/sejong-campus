import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../../chat/domain/entities/chat.dart';
import '../../../chat/presentation/providers/chat_rooms_provider.dart';
import '../../club_providers.dart';
import '../../domain/entities/club.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_member_view.dart';
import '../widgets/club_parts.dart';

/// 부원 명단. 넣고 빼는 일은 운영진의 명부 화면에 있다.
class ClubMembersPage extends ConsumerStatefulWidget {
  const ClubMembersPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<ClubMembersPage> createState() => _ClubMembersPageState();
}

class _ClubMembersPageState extends ConsumerState<ClubMembersPage> with OneRequest {
  Future<void> _leave({required bool managed}) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '동아리에서 빠질까요?',
      message: managed ? '부원 명단에서만 빠지고 운영진은 그대로예요.' : '이 동아리의 채팅방에서도 모두 나가요. 행사에 낸 신청서와 참가비 기록은 남아요. 운영진이 다시 넣을 수 있어요.',
      confirmLabel: '빠지기',
    );
    if (!confirmed) return;
    if (!await send(() => ref.read(clubRepositoryProvider).leave(widget.id)) || !mounted) return;
    showNotice(context, '부원에서 빠졌어요');
    refreshPeople(ref, widget.id);
    ref.invalidate(chatRoomsProvider(ChatDomain.club));
    context.canPop() ? context.pop() : context.go('/clubs/${widget.id}');
  }

  @override
  Widget build(BuildContext context) =>
      ClubMemberView(title: '부원', what: '부원 명단을', provider: clubMembersProvider(widget.id), builder: _content);

  List<Widget> _content(ClubMembers people, MyClubs mine) => [
    ClubHeading('운영진', count: '${people.managers.length}'),
    for (final person in people.managers) _PersonRow(person),
    ClubHeading('부원', count: '${people.members.length}'),
    if (people.members.isEmpty) const ClubNote('부원이 들어오면 여기에 보여요.'),
    for (final person in people.members) _PersonRow(person),
    if (mine.isJoined(widget.id))
      ClubButtons([('동아리에서 빠지기', isBusy ? null : () => _leave(managed: mine.gradeIn(widget.id) != null))]),
  ];
}

class _PersonRow extends StatelessWidget {
  const _PersonRow(this.person);

  final ClubPerson person;

  @override
  Widget build(BuildContext context) => ClubTapRow(
    title: person.name,
    about: [?person.grade?.label, ?person.studentId, if (person.mine) '나'].join(' · '),
    lead: AvatarImage(person.avatar, size: 40),
    onTap: null,
  );
}
