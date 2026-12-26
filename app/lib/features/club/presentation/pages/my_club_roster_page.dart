import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../club_providers.dart';
import '../../domain/entities/club.dart';
import '../../domain/entities/club_office.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_fields.dart';
import '../widgets/club_member_view.dart';
import '../widgets/club_parts.dart';
import '../widgets/club_sheet.dart';

const _empty = '아직 비어 있어요';

/// 부원이 동아리 명부에 적힌 내 정보를 확인한다.
class MyClubRosterPage extends ConsumerStatefulWidget {
  const MyClubRosterPage({super.key, required this.id});

  final String id;

  @override
  ConsumerState<MyClubRosterPage> createState() => _MyClubRosterPageState();
}

class _MyClubRosterPageState extends ConsumerState<MyClubRosterPage>
    with OneRequest, KeepsDraft<MyClubRosterPage, String> {
  /// 적던 고칠 점. 판을 닫아도 남긴다.
  final _correction = TextEditingController();

  @override
  String get draftName => 'club-correction ${widget.id}';

  @override
  String get draft => _correction.text;

  @override
  set draft(String kept) => _correction.text = kept;

  @override
  void dispose() {
    _correction.dispose();
    super.dispose();
  }

  void _refresh() {
    ref.invalidate(myClubRosterProvider(widget.id));
    ref.invalidate(clubRosterProvider(widget.id));
    refreshActivity(ref);
  }

  Future<void> _confirm() async {
    if (!await send(() => ref.read(clubOfficeRepositoryProvider).confirmRoster(widget.id)) || !mounted) return;
    showNotice(context, '명부를 확인했어요');
    _refresh();
  }

  Future<void> _ask() async {
    final sent = await showAppBottomSheet<bool>(
      context,
      builder: (_) => _CorrectionSheet(
        controller: _correction,
        onSend: (message) => ref.read(clubOfficeRepositoryProvider).requestCorrection(widget.id, message),
      ),
    );
    if (sent == null || !mounted) return;
    _correction.clear();
    showNotice(context, '고칠 점을 보냈어요');
    _refresh();
  }

  @override
  Widget build(BuildContext context) =>
      ClubMemberView(title: '내 명부 정보', what: '명부를', provider: myClubRosterProvider(widget.id), builder: _content);

  List<Widget> _content(MyClubRoster roster, MyClubs mine) => [
    ClubNote('${roster.clubName} 명부에 이렇게 적혀 있어요. 학교에서 받은 정보예요.'),
    const SizedBox(height: AppSpace.s8),
    for (final (label, value) in [
      ('이름', roster.name),
      ('학번', roster.studentId),
      ('계열', roster.track),
      ('학과', roster.department),
      ('재학 상태', roster.enrollmentStatus),
    ])
      ClubFact(label, value ?? _empty),
    if (roster.correction case final correction?) ...[
      const ClubHeading('고칠 점을 보냈어요'),
      ClubNote(correction),
    ] else if (roster.confirmed)
      const ClubNote('확인했어요. 정보가 달라지면 고칠 점을 보내 주세요.'),
    if (!roster.confirmed) const ClubNote('"맞아요"를 누르면 동아리 운영진에게 재학 상태도 보여요.'),
    if (roster.confirmed)
      ClubButtons([(roster.correction == null ? '고칠 게 있어요' : '고칠 점 다시 쓰기', _ask)])
    else
      ClubPair([
        (label: roster.correction == null ? '고칠 게 있어요' : '고칠 점 다시 쓰기', selected: false, onPressed: _ask),
        (label: '맞아요', selected: true, onPressed: isBusy ? null : _confirm),
      ]),
  ];
}

/// 고칠 점을 적는 판. 보내면 true로 닫히고, 안 되면 까닭을 알리고 그대로 있다.
class _CorrectionSheet extends StatefulWidget {
  const _CorrectionSheet({required this.controller, required this.onSend});

  final TextEditingController controller;
  final Future<void> Function(String message) onSend;

  @override
  State<_CorrectionSheet> createState() => _CorrectionSheetState();
}

class _CorrectionSheetState extends State<_CorrectionSheet> with OneRequest {
  @override
  Widget build(BuildContext context) {
    final message = widget.controller.text.trim();
    return ClubSheet(
      title: '어떤 점이 달라요?',
      about: '동아리 운영진에게 보여요.',
      actionLabel: '보내기',
      onAction: isBusy || message.isEmpty
          ? null
          : () async {
              if (await send(() => widget.onSend(message)) && context.mounted) Navigator.pop(context, true);
            },
      children: [
        ClubTextArea(
          label: '고칠 점',
          hint: '이번 학기에 전과해서 학과가 달라요',
          controller: widget.controller,
          maxLength: 200,
          lines: 3,
          onChanged: (_) => setState(() {}),
        ),
      ],
    );
  }
}
