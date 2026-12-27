import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/section_failed.dart';
import '../club_labels.dart';
import '../providers/club_data_providers.dart';
import 'club_parts.dart';
import 'club_rows.dart';

const _max = 3;
const _places = [
  ('공지', 'notices'),
  ('행사', 'events'),
  ('투표', 'polls'),
  ('채팅방', 'rooms'),
  ('부원', 'members'),
  ('내 명부', 'roster/me'),
];

/// 동아리 소개의 위쪽에서 부원에게 보이는 것: 다른 화면으로 가는 버튼, 할 일, 공지, 다가오는 행사, 진행 중인 투표.
class ClubMemberHome extends ConsumerWidget {
  const ClubMemberHome({super.key, required this.clubId, required this.managed});

  final String clubId;
  final bool managed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(clubHomeProvider(clubId)), home = async.value;
    final base = '/clubs/$clubId';
    List<Widget> part(String title, List<Widget> rows, {String? count, String? path}) => [
      if (rows.isNotEmpty) ...[
        ClubHeading(title, count: count),
        ...rows,
        if (path != null) AppLinkButton(label: '모두 보기', arrow: true, onPressed: () => context.push('$base/$path')),
      ],
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppSpace.s8),
        ClubButtons([
          if (managed) ('동아리 관리하기', () => context.push('$base/manage')),
          for (final (label, path) in _places) (label, () => context.push('$base/$path')),
        ]),
        if (async.hasError && !async.isLoading)
          SectionFailed(
            '동아리 소식을 불러오지 못했어요. ${errorMessageOf(async.error!)}',
            onRetry: () => ref.invalidate(clubHomeProvider(clubId)),
          ),
        if (home != null) ...[
          ...part('내가 할 일', count: '${home.tasks.length}', [
            for (final (:title, :about, :path) in home.tasks.map((it) => taskText(clubId, it)))
              ClubTapRow(title: title, state: about, isTodo: true, onTap: () => context.push(path)),
          ]),
          ...part('공지', count: home.unreadNotices > 0 ? '새 공지 ${home.unreadNotices}' : null, path: 'notices', [
            for (final notice in home.notices.take(_max)) ClubNoticeRow(clubId: clubId, notice: notice),
          ]),
          ...part('다가오는 행사', path: 'events', [
            for (final event in home.events.take(_max)) ClubEventRow(clubId: clubId, event: event),
          ]),
          ...part('진행 중인 투표', path: 'polls', [
            for (final poll in home.polls.take(_max)) ClubPollRow(clubId: clubId, poll: poll),
          ]),
        ],
      ],
    );
  }
}
