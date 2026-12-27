import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/app_line_tabs.dart';
import '../../../../core/widgets/back_scaffold.dart';
import '../../../../core/widgets/write_scaffold.dart';
import '../../domain/entities/club_activity.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_paged_list.dart';
import '../widgets/club_rows.dart';

class ClubNoticesPage extends StatelessWidget {
  const ClubNoticesPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) => _ListPage(
    clubId: id,
    title: '공지',
    create: '공지 쓰기',
    kind: ClubActivity.notices,
    body: ClubPagedList(
      page: (page) => clubNoticesProvider((clubId: id, page: page)),
      what: '공지를',
      empty: '공지가 올라오면 여기에 보여요.',
      row: (notice) => ClubNoticeRow(clubId: id, notice: notice),
    ),
  );
}

class ClubEventsPage extends StatefulWidget {
  const ClubEventsPage({super.key, required this.id});

  final String id;

  @override
  State<ClubEventsPage> createState() => _ClubEventsPageState();
}

class _ClubEventsPageState extends State<ClubEventsPage> {
  bool _past = false;

  @override
  Widget build(BuildContext context) {
    final past = _past;
    return _ListPage(
      clubId: widget.id,
      title: '행사',
      create: '행사 만들기',
      kind: ClubActivity.events,
      body: Column(
        children: [
          AppLineTabs(
            options: const [(false, '다가오는 행사'), (true, '지난 행사')],
            selected: past,
            onSelect: (past) => setState(() => _past = past),
          ),
          Expanded(
            child: ClubPagedList(
              key: ValueKey(past),
              page: (page) => clubEventsProvider((clubId: widget.id, page: page, past: past)),
              what: '행사를',
              empty: past ? '끝난 행사가 여기에 모여요.' : '행사가 올라오면 여기에 보여요.',
              row: (event) => ClubEventRow(clubId: widget.id, event: event),
            ),
          ),
        ],
      ),
    );
  }
}

class ClubPollsPage extends StatelessWidget {
  const ClubPollsPage({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context) => _ListPage(
    clubId: id,
    title: '투표',
    create: '투표 만들기',
    kind: ClubActivity.polls,
    body: ClubPagedList(
      page: (page) => clubPollsProvider((clubId: id, page: page)),
      what: '투표를',
      empty: '투표가 시작되면 여기에 보여요.',
      row: (poll) => ClubPollRow(clubId: id, poll: poll),
    ),
  );
}

/// 목록 화면의 틀. 새로 만드는 버튼은 운영진에게만 보인다.
class _ListPage extends ConsumerWidget {
  const _ListPage({
    required this.clubId,
    required this.title,
    required this.create,
    required this.kind,
    required this.body,
  });

  final String clubId;
  final String title;
  final String create;
  final ClubActivity kind;
  final Widget body;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final managed = ref.watch(myClubsProvider).value?.gradeIn(clubId) != null;
    return BackScaffold(
      title: title,
      body: WriteScaffold(
        label: create,
        onWrite: managed ? () => context.push('/clubs/$clubId/${kind.name}/new') : null,
        body: body,
      ),
    );
  }
}
