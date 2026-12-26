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
    ref.invalidate(clubRosterProvider(widget.id));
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
  Widget build(BuildContext context) =>
      ClubMemberView(title: '부원과 명부', what: '명부를', provider: clubRosterProvider(widget.id), builder: _content);

  List<Widget> _content(ClubRoster roster, MyClubs mine) {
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
      const ClubNote('여러 명이면 학번을 줄을 바꾸거나 쉼표로 나눠 붙여 넣어 보세요.'),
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
