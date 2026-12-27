import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/search_text.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/image_viewer.dart' show saveFile;
import '../../../../core/widgets/notice_toast.dart';
import '../../../campus_guide/presentation/widgets/folded.dart';
import '../../club_providers.dart';
import '../../domain/entities/club.dart';
import '../../domain/entities/club_office.dart';
import '../club_labels.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_fields.dart';
import '../widgets/club_member_view.dart';
import '../widgets/club_parts.dart';
import '../widgets/club_search_field.dart';
import '../widgets/join_requests.dart';
import '../widgets/roster_entry_sheet.dart';

/// 부원과 명부. 고칠 점이 있는 사람이 먼저다.
class ClubRosterPage extends ConsumerStatefulWidget {
  const ClubRosterPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<ClubRosterPage> createState() => _ClubRosterPageState();
}

class _ClubRosterPageState extends ConsumerState<ClubRosterPage> with OneRequest {
  final _query = TextEditingController(), _studentIds = TextEditingController();
  ClubMembersAdded? _added;

  /// 여러 명을 고르는 동안 고른 가입 신청의 id. 고르고 있지 않으면 null이다.
  Set<String>? _picked;

  @override
  void dispose() {
    _query.dispose();
    _studentIds.dispose();
    super.dispose();
  }

  Future<void> _ask(int waiting) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '$waiting명에게 확인을 부탁할까요?',
      message: '아직 확인하지 않은 부원에게 알림을 보내요. 하루에 한 번 보낼 수 있어요.',
      confirmLabel: '보내기',
    );
    if (!confirmed) return;
    int? asked;
    await send(() async => asked = await ref.read(clubOfficeRepositoryProvider).askRoster(widget.id));
    if (asked == null || !mounted) return;
    showNotice(context, '$asked명에게 확인을 부탁했어요');
    refreshPeople(ref, widget.id);
  }

  Future<void> _download() => send(() async {
    final bytes = await ref.read(clubOfficeRepositoryProvider).downloadRoster(widget.id);
    if (mounted) await saveFile(context, (name: '동아리 명부.csv', contentType: 'text/csv', bytes: bytes));
  });

  Future<void> _open(ClubRosterEntry entry) async {
    final done = await showAppBottomSheet<String>(
      context,
      builder: (_) => RosterEntrySheet(clubId: widget.id, entry: entry),
    );
    if (done == null || !mounted) return;
    showNotice(context, done);
    refreshPeople(ref, widget.id);
  }

  Future<void> _add(List<String> studentIds) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final added = await send(() async {
      _added = await ref.read(clubRepositoryProvider).addMembers(widget.id, studentIds);
    });
    if (!added) return;
    _studentIds.clear();
    refreshPeople(ref, widget.id);
  }

  @override
  Widget build(BuildContext context) => ClubMemberView(
    title: '부원과 명부',
    what: '명부를',
    provider: clubPeopleProvider(widget.id),
    builder: _content,
    bottom: (found) => _picked == null || found.joins.requests.isEmpty ? null : _pickedButtons(found.joins),
  );

  /// 고른 신청. 처리하고 다시 받으면 이미 없는 신청은 빠진다.
  Widget _pickedButtons(ClubJoinRequests joins) {
    final chosen = [
      for (final it in joins.requests)
        if (_picked!.contains(it.id)) it,
    ];
    final count = chosen.isEmpty ? '' : '${chosen.length}명 ';
    return JoinButtons(
      rejectLabel: '$count거절하기',
      approveLabel: '$count승인하기',
      onReject: isBusy || chosen.isEmpty ? null : () => _reject(chosen, joins.rejectReason),
      onApprove: isBusy || chosen.isEmpty ? null : () => _approve(chosen),
    );
  }

  Future<void> _handle(
    List<ClubJoinRequest> requests,
    String did,
    Future<int> Function(List<String> ids) action,
  ) async {
    int? handled;
    await send(() async => handled = await action([for (final it in requests) it.id]));
    if (!mounted) return;
    // 이미 처리한 신청이면 실패해도 목록을 다시 받는다
    setState(() => _picked = null);
    refreshPeople(ref, widget.id);
    if (handled case final count?) {
      showNotice(context, '${count == requests.length ? joinNames(requests) : '$count명'}을 $did했어요');
    }
  }

  Future<void> _approve(List<ClubJoinRequest> requests) =>
      _handle(requests, '승인', (ids) => ref.read(clubOfficeRepositoryProvider).approveJoin(widget.id, ids));

  Future<void> _approveAll(List<ClubJoinRequest> requests) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '${requests.length}명을 모두 승인할까요?',
      message: '승인하면 바로 부원이 돼서 공지, 행사, 채팅방을 볼 수 있어요.',
      confirmLabel: '모두 승인하기',
    );
    if (confirmed) await _approve(requests);
  }

  Future<void> _reject(List<ClubJoinRequest> requests, String initial) async {
    final reason = await showAppBottomSheet<String>(
      context,
      builder: (_) => JoinRejectSheet(names: joinNames(requests), reason: initial),
    );
    if (reason == null || !mounted) return;
    await _handle(requests, '거절', (ids) => ref.read(clubOfficeRepositoryProvider).rejectJoin(widget.id, ids, reason));
  }

  List<Widget> _content(({ClubRoster roster, ClubJoinRequests joins}) found, MyClubs mine) => [
    if (found.joins.requests.isNotEmpty || found.joins.isAccepting) ...[
      JoinRequests(
        requests: found.joins.requests,
        isLeader: mine.gradeIn(widget.id) != ClubGrade.staff,
        isBusy: isBusy,
        picked: _picked,
        onPicked: (picked) => setState(() => _picked = picked),
        onApprove: (it) => _approve([it]),
        onReject: (it) => _reject([it], found.joins.rejectReason),
        onApproveAll: () => _approveAll(found.joins.requests),
      ),
      const ClubHeading('부원'),
    ],
    ..._roster(found.roster),
  ];

  List<Widget> _roster(ClubRoster roster) {
    final (:unconfirmed, :corrections, :entries, :excluded, :askedOn) = roster;
    final waiting = entries.where((it) => !it.confirmed && it.correction == null).length;
    final matches = searchMatcher(_query.text);
    final found = entries.where(
      (it) => matches([
        it.name,
        it.studentId,
        it.track ?? '',
        it.department ?? '',
        ?it.phone,
        ?it.phone?.replaceAll('-', ''),
      ]),
    );
    final shown = [...found.where((it) => it.correction != null), ...found.where((it) => it.correction == null)];
    return [
      ClubNote(
        [
          '${entries.length}명',
          unconfirmed > 0 ? '확인 전 $unconfirmed명' : '모두 확인했어요',
          if (corrections > 0) '고칠 점 $corrections개',
        ].join(' · '),
      ),
      const ClubNote('전화번호와 재학 상태는 본인이 확인한 뒤에 보여요.'),
      ClubButtons([
        if (waiting > 0)
          isDoneToday(askedOn) ? ('오늘 확인을 부탁했어요', null) : ('확인 부탁하기', isBusy ? null : () => _ask(waiting)),
        ('파일로 내려받기', isBusy ? null : _download),
      ]),
      const SizedBox(height: AppSpace.s8),
      ClubSearchField(hint: '이름, 학번, 학과, 전화번호', controller: _query, onChanged: (_) => setState(() {})),
      const SizedBox(height: AppSpace.s8),
      if (shown.isEmpty) ClubNote(entries.isEmpty ? '부원을 넣으면 여기에 보여요.' : '맞는 부원을 찾지 못했어요. 다른 낱말로 검색해 보세요.'),
      for (final entry in shown) _row(entry),
      if (excluded.isNotEmpty)
        Folded(
          title: '휴학, 졸업, 수료한 사람 ${excluded.length}명',
          children: [const ClubNote('내려받는 명부에는 넣지 않아요'), for (final entry in excluded) _row(entry)],
        ),
      ..._addMembers(),
    ];
  }

  Widget _row(ClubRosterEntry entry) => ClubTapRow(
    title: entry.name,
    about: [
      [entry.studentId, ?entry.track, ?entry.department].join(' · '),
      ?entry.phone,
      if (entry.confirmed) ['확인했어요', ?entry.enrollmentStatus].join(' · ') else if (entry.correction == null) '확인 전이에요',
    ].join('\n'),
    state: entry.correction ?? '',
    isTodo: true,
    onTap: () => _open(entry),
  );

  List<Widget> _addMembers() {
    final studentIds = studentIdsOf(_studentIds.text);
    return [
      const ClubHeading('학번으로 부원 넣기'),
      const ClubNote('여러 명이면 학번을 줄을 바꾸거나 쉼표로 나눠 붙여 넣어 보세요. 승인 없이 바로 부원이 돼요.'),
      const SizedBox(height: AppSpace.s8),
      ClubTextArea(label: '학번', controller: _studentIds, maxLength: 10000, lines: 3, onChanged: (_) => setState(() {})),
      const SizedBox(height: AppSpace.s12),
      AppButton(
        label: studentIds.length > 1 ? '${studentIds.length}명 부원으로 넣기' : '부원으로 넣기',
        neutral: true,
        onPressed: isBusy || studentIds.isEmpty ? null : () => _add(studentIds),
      ),
      if (_added case final added?)
        Semantics(
          liveRegion: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [for (final line in addedLines(added)) ClubNote(line)],
          ),
        ),
    ];
  }
}
