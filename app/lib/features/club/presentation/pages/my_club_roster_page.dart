import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/phone.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_text_field.dart';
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

  /// 명부를 받으면 저장한 번호나 다른 동아리에 적은 번호로 채운다.
  TextEditingController? _phone;

  @override
  String get draftName => 'club-correction ${widget.id}';

  @override
  String get draft => _correction.text;

  @override
  set draft(String kept) => _correction.text = kept;

  @override
  void dispose() {
    _correction.dispose();
    _phone?.dispose();
    super.dispose();
  }

  void _refresh() {
    ref.invalidate(myClubRosterProvider(widget.id));
    ref.invalidate(clubRosterProvider(widget.id));
    refreshActivity(ref);
  }

  Future<void> _confirm({required bool isConfirmed}) async {
    final phone = dashed(_phone!.text);
    if (!phonePattern.hasMatch(phone)) return showErrorNotice(context, '전화번호를 010-0000-0000처럼 적어 주세요.');
    FocusManager.instance.primaryFocus?.unfocus();
    if (!await send(() => ref.read(clubOfficeRepositoryProvider).confirmRoster(widget.id, phone)) || !mounted) return;
    _phone!.text = phone;
    showNotice(context, isConfirmed ? '전화번호를 저장했어요' : '명부를 확인했어요');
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

  List<Widget> _content(MyClubRoster roster, MyClubs mine) {
    final phone = _phone ??= TextEditingController(text: roster.phone ?? roster.suggestedPhone);
    final isChanged = dashed(phone.text) != (roster.phone ?? '');
    return [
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
      const SizedBox(height: AppSpace.s16),
      AppTextField(
        label: '전화번호',
        hint: '010-0000-0000',
        controller: phone,
        maxLength: 20,
        keyboardType: TextInputType.phone,
        autofillHints: const [AutofillHints.telephoneNumber],
        onChanged: (_) => setState(() {}),
      ),
      if (roster.suggestedPhone != null && phone.text == roster.suggestedPhone)
        const ClubNote('다른 동아리 명부에 적은 번호를 넣었어요. 저장하기 전에 확인해 주세요.'),
      const ClubNote('전화번호와 재학 상태는 동아리 운영진이 보고, 다른 부원에게는 보이지 않아요.'),
      if (!roster.confirmed) const ClubNote('"맞아요"를 누르면 저장하고 보여 줘요.'),
      ClubPair([
        (label: roster.correction == null ? '고칠 게 있어요' : '고칠 점 다시 쓰기', selected: false, onPressed: _ask),
        (
          label: roster.confirmed ? '전화번호 저장하기' : '맞아요',
          selected: true,
          onPressed: isBusy || (roster.confirmed && !isChanged) ? null : () => _confirm(isConfirmed: roster.confirmed),
        ),
      ]),
    ];
  }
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
