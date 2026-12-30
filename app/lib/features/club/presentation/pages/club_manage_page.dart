import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../domain/entities/club.dart';
import '../../domain/entities/club_office.dart';
import '../interview_labels.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_member_view.dart';
import '../widgets/club_parts.dart';
import '../widgets/club_quick_menu.dart';
import '../widgets/join_requests.dart';
import '../widgets/recruit_steps.dart';

const _guides = 'manage/guides';

const _quick = [
  (path: 'notices/new', icon: clubBellPath, label: '공지 쓰기'),
  (path: 'events/new', icon: clubCalendarPath, label: '행사 만들기'),
  (path: 'polls/new', icon: clubBarsPath, label: '투표 만들기'),
  (path: 'manage/invite', icon: clubLinkPath, label: '초대하기'),
];

const _menu = [
  ('모집', [(path: 'manage/recruits', label: '모집과 지원서'), (path: 'manage/posts', label: '소개와 소식')]),
  (
    '부원',
    [
      (path: 'manage/roster', label: '부원과 명부'),
      (path: 'manage/managers', label: '운영진'),
      (path: 'manage/invite', label: '초대 링크'),
    ],
  ),
  (
    '활동',
    [
      (path: 'notices', label: '공지'),
      (path: 'events', label: '행사'),
      (path: 'polls', label: '투표'),
      (path: 'rooms', label: '채팅방'),
    ],
  ),
  ('설정', [(path: _guides, label: '세종캠퍼스 안내'), (path: 'manage/transfer', label: '다음 운영진에게 넘기기')]),
];

/// 운영진 페이지의 첫 화면: 바로 하기, 진행 중인 모집, 지금 할 일, 메뉴.
class ClubManagePage extends ConsumerWidget {
  const ClubManagePage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ClubMemberView(
    title: '동아리 관리',
    what: '동아리를',
    provider: clubManageTasksProvider(id),
    builder: (tasks, mine) => _content(context, tasks, mine.gradeIn(id)),
  );

  List<Widget> _content(BuildContext context, ClubManageTasks tasks, ClubGrade? grade) {
    void open(String path) => context.push('/clubs/$id/$path');
    final (:name, :memberCount, :joins, :corrections, :unconfirmed, :recruits, :guides, :invitations) = tasks;
    return [
      Semantics(header: true, child: Text(keepWords('$name 관리'), style: Theme.of(context).textTheme.headlineMedium)),
      ClubNote('$memberCount명이 함께하고 있어요'),
      ClubQuickMenu([
        for (final (:path, :icon, :label) in _quick) (icon: icon, label: label, count: 0, onTap: () => open(path)),
      ]),
      for (final it in recruits) ...[
        ClubHeading(it.title),
        RecruitSteps(process: it.process, current: currentStep(it)),
        ClubTapRow(title: nextTask(it), onTap: () => open('manage/recruits/${it.postId}')),
      ],
      if (joins > 0 || corrections > 0 || unconfirmed > 0 || invitations.isNotEmpty || guides.isNotEmpty) ...[
        const ClubHeading('지금 할 일'),
        if (joins > 0) JoinRequestsRow(count: joins, grade: grade, onTap: () => open('manage/roster')),
        for (final guide in guides)
          ClubTapRow(
            title: guide.title,
            state: '세종캠퍼스에서 새 안내를 보냈어요',
            isTodo: true,
            onTap: () => open('$_guides/${guide.id}'),
          ),
        if (corrections > 0)
          ClubTapRow(
            title: '명부에 고칠 점 $corrections개',
            state: '부원이 보낸 내용을 확인해 주세요',
            isTodo: true,
            onTap: () => open('manage/roster'),
          ),
        for (final event in invitations)
          ClubTapRow(
            title: event.title,
            state: '함께 여는 행사에 초대받았어요',
            isTodo: true,
            onTap: () => open('events/${event.id}'),
          ),
        if (unconfirmed > 0)
          ClubTapRow(
            title: '명부 확인 전 $unconfirmed명',
            about: '명부 화면에서 확인을 부탁할 수 있어요',
            onTap: () => open('manage/roster'),
          ),
      ],
      for (final (title, items) in _menu) ...[
        ClubHeading(title),
        for (final (:path, :label) in items)
          // 안내는 회장과 부회장만 본다
          if (path != _guides || grade != ClubGrade.staff) ClubTapRow(title: label, onTap: () => open(path)),
      ],
    ];
  }
}
