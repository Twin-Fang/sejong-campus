import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/section_failed.dart';
import '../club_labels.dart';
import '../providers/club_data_providers.dart';
import 'club_parts.dart';
import 'club_quick_menu.dart';
import 'club_rows.dart';

const _max = 3;
const _places = [
  (path: 'notices', icon: clubBellPath, label: '공지'),
  (path: 'events', icon: clubCalendarPath, label: '행사'),
  (path: 'polls', icon: clubBarsPath, label: '투표'),
  (path: 'rooms', icon: clubChatPath, label: '채팅방'),
  (path: 'members', icon: clubPeoplePath, label: '부원'),
];

/// 동아리 소개의 위쪽에서 부원에게 보이는 것: 메뉴, 할 일, 새 소식, 내 명부.
class ClubMemberHome extends ConsumerWidget {
  const ClubMemberHome({super.key, required this.clubId});

  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(clubHomeProvider(clubId)), home = async.value;
    final base = '/clubs/$clubId';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClubQuickMenu([
          for (final (:path, :icon, :label) in _places)
            (
              icon: icon,
              label: label,
              count: path == 'notices' ? home?.unreadNotices ?? 0 : 0,
              onTap: () => context.push('$base/$path'),
            ),
        ]),
        if (async.hasError && !async.isLoading)
          SectionFailed(
            '동아리 소식을 불러오지 못했어요. ${errorMessageOf(async.error!)}',
            onRetry: () => ref.invalidate(clubHomeProvider(clubId)),
          ),
        if (home != null) ...[
          if (home.tasks.isNotEmpty) ClubHeading('내가 할 일', count: '${home.tasks.length}'),
          for (final (:title, :about, :path) in home.tasks.map((it) => taskText(clubId, it)))
            ClubTapRow(title: title, state: about, isTodo: true, onTap: () => context.push(path)),
          if (home.notices.isNotEmpty || home.events.isNotEmpty || home.polls.isNotEmpty) const ClubHeading('새 소식'),
          for (final notice in home.notices.take(_max)) ClubNoticeRow(clubId: clubId, notice: notice, kind: '공지'),
          for (final event in home.events.take(_max)) ClubEventRow(clubId: clubId, event: event, kind: '행사'),
          for (final poll in home.polls.take(_max)) ClubPollRow(clubId: clubId, poll: poll, kind: '투표'),
        ],
        const SizedBox(height: AppSpace.s16),
        ClubTapRow(title: '내 명부', about: '학교 명부에 올라간 내 정보를 봐요', onTap: () => context.push('$base/roster/me')),
      ],
    );
  }
}
