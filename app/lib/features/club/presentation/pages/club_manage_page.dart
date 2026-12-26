import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/widgets/line_icon.dart';
import '../../domain/entities/club.dart';
import '../../domain/entities/club_office.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_member_view.dart';
import '../widgets/club_parts.dart';
import '../widgets/join_requests.dart';

const _listPath = 'M5 7h14M5 12h14M5 17h14';
const _bellPath = 'M6.500 16.500V11a5.500 5.500 0 0 1 11 0v5.500l1.500 1.500H5ZM10.500 20.500h3';
const _calendarPath =
    'M6 6h12a1.500 1.500 0 0 1 1.500 1.500v10A1.500 1.500 0 0 1 18 19H6a1.500 1.500 0 0 1-1.500-1.500v-10'
    'A1.500 1.500 0 0 1 6 6ZM8.500 4v4M15.500 4v4M4.500 11h15';
const _barsPath = 'M6 19v-6M12 19V5M18 19V9';
const _flagPath = 'M6 20V5M6 5h12l-2.500 4L18 13H6';
const _peoplePath =
    'M9 5a3 3 0 1 0 0 6a3 3 0 1 0 0-6M3.500 19a5.500 5.500 0 0 1 11 0M15.500 5.400a3 3 0 0 1 0 5.200'
    'M17 14.200a5.500 5.500 0 0 1 3.500 4.800';
const _linkPath =
    'M10 14a4 4 0 0 0 5.700 0l3-3A4 4 0 0 0 13 5.300l-1.200 1.200M14 10a4 4 0 0 0-5.700 0l-3 3A4 4 0 0 0 11 18.700l1.200-1.200';
const _penPath = 'M5 19l1-4L16.500 4.500l3 3L9 18Z';
const _chatPath = 'M5 5h14a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1h-8l-5 3v-3H5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1Z';
const _personPath = 'M12 5a3.500 3.500 0 1 0 0 7a3.500 3.500 0 1 0 0-7M5 20a7 7 0 0 1 14 0';

const _guides = 'manage/guides';

const _menu = [
  (path: 'manage/roster', icon: _listPath, label: '부원과 명부', about: '가입 신청과 명부를 봐요'),
  (path: 'notices', icon: _bellPath, label: '공지', about: '누가 읽었는지 봐요'),
  (path: 'events', icon: _calendarPath, label: '행사', about: '참석을 받고 다른 동아리를 초대해요'),
  (path: 'polls', icon: _barsPath, label: '투표', about: '부원의 의견을 모아요'),
  (path: 'manage/recruits', icon: _flagPath, label: '모집과 지원서', about: '모집 글을 쓰고 지원서를 봐요'),
  (path: 'manage/managers', icon: _peoplePath, label: '운영진', about: '회장, 부회장, 운영진을 봐요'),
  (path: _guides, icon: _bellPath, label: '세종캠퍼스 안내', about: '세종캠퍼스가 보낸 안내를 다시 봐요'),
  (path: 'manage/invite', icon: _linkPath, label: '초대 링크', about: '링크로 가입 신청을 받아요'),
  (path: 'manage/posts', icon: _penPath, label: '소개와 소식', about: '누구나 보는 글을 고쳐요'),
  (path: 'rooms', icon: _chatPath, label: '채팅방', about: '부원과 이야기하는 방을 만들어요'),
  (path: 'manage/transfer', icon: _personPath, label: '다음 운영진에게 넘기기', about: '내가 맡은 일을 넘겨요'),
];

/// 운영진 페이지의 첫 화면: 지금 할 일, 바로 하기, 메뉴.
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
      if (joins > 0 ||
          corrections > 0 ||
          unconfirmed > 0 ||
          recruits.isNotEmpty ||
          invitations.isNotEmpty ||
          guides.isNotEmpty) ...[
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
        for (final it in recruits)
          ClubTapRow(
            title: '새 지원서 ${it.undecided}개',
            about: it.title,
            state: '합격인지 정해 주세요',
            isTodo: true,
            onTap: () => open('manage/recruits/${it.postId}'),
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
      const ClubHeading('바로 하기'),
      ClubButtons([
        ('부원에게 공지 보내기', () => open('notices/new')),
        ('행사 만들기', () => open('events/new')),
        ('투표 만들기', () => open('polls/new')),
      ]),
      const ClubHeading('메뉴'),
      for (final (:path, :icon, :label, :about) in _menu)
        // 안내는 회장과 부회장만 본다
        if (path != _guides || grade != ClubGrade.staff)
          ClubTapRow(title: label, about: about, lead: LineIcon(icon), onTap: () => open(path)),
    ];
  }
}
