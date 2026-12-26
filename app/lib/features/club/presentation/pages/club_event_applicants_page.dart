import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_chip.dart';
import '../../../../core/widgets/image_viewer.dart' show saveFile;
import '../../../../core/widgets/notice_toast.dart';
import '../../../auth/presentation/widgets/avatar_image.dart';
import '../../club_providers.dart';
import '../../domain/entities/club.dart';
import '../../domain/entities/club_activity.dart';
import '../../domain/entities/club_event_form.dart';
import '../event_form_labels.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_member_view.dart';
import '../widgets/club_parts.dart';
import '../widgets/club_sheet.dart';
import '../widgets/fee_card.dart';

/// 행사에 신청한 사람. 여는 동아리의 운영진이 참가비 상태로 골라 보고 한 명씩 연다.
class ClubEventApplicantsPage extends ConsumerStatefulWidget {
  const ClubEventApplicantsPage({super.key, required this.id, required this.eventId});

  final String id;
  final String eventId;

  @override
  ConsumerState<ClubEventApplicantsPage> createState() => _ClubEventApplicantsPageState();
}

class _ClubEventApplicantsPageState extends ConsumerState<ClubEventApplicantsPage> with OneRequest {
  late final _provider = clubEventApplicantsProvider((clubId: widget.id, id: widget.eventId));
  PaymentFilter _filter = PaymentFilter.all;

  Future<void> _download() => send(() async {
    final bytes = await ref.read(clubEventFormRepositoryProvider).download(widget.id, widget.eventId);
    if (mounted) await saveFile(context, (name: '행사 참석 신청서.csv', contentType: 'text/csv', bytes: bytes));
  });

  Future<void> _remind(ClubEventApplicants found) async {
    final toUnpaid = await showAppBottomSheet<bool>(context, builder: (_) => _RemindSheet(found: found));
    if (toUnpaid == null || !mounted) return;
    int? reminded;
    await send(
      () async => reminded = await (toUnpaid
          ? ref.read(clubEventFormRepositoryProvider).remindFee(widget.id, widget.eventId)
          : ref.read(clubActivityRepositoryProvider).remind(widget.id, ClubActivity.events, widget.eventId)),
    );
    if (reminded == null || !mounted) return;
    showNotice(context, '$reminded명에게 다시 알렸어요');
    ref.invalidate(_provider);
  }

  @override
  Widget build(BuildContext context) =>
      ClubMemberView(title: '신청한 사람', what: '신청서를', provider: _provider, builder: _content);

  List<Widget> _content(ClubEventApplicants found, MyClubs mine) {
    final textTheme = Theme.of(context).textTheme;
    final fee = found.form.fee, applicants = found.applicants;
    final unanswered = found.answerOpen && found.unanswered > 0 ? ' · 답하지 않은 사람 ${found.unanswered}명' : '';
    final shown = fee == null ? applicants : _filter.pick(applicants);
    return [
      Semantics(header: true, child: Text(keepWords(found.name), style: textTheme.headlineMedium)),
      if (fee == null)
        ClubNote('${applicants.length}명이 신청했어요$unanswered')
      else ...[
        const SizedBox(height: AppSpace.s12),
        Text('모인 금액', style: textTheme.bodyMedium),
        Text(wonText(found.collected), style: textTheme.headlineMedium),
        ClubNote('${applicants.length}명 가운데 ${PaymentFilter.paid.pick(applicants).length}명이 냈어요$unanswered'),
      ],
      ClubButtons([
        if (!found.canceled && (fee != null || found.answerOpen)) ('다시 알리기', isBusy ? null : () => _remind(found)),
        if (applicants.isNotEmpty) ('엑셀로 받기', isBusy ? null : _download),
      ]),
      if (fee != null)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
          child: Wrap(
            spacing: AppSpace.s8,
            runSpacing: AppSpace.s8,
            children: [
              for (final filter in PaymentFilter.values)
                AppChip(
                  label: '${filter.label} ${filter.pick(applicants).length}',
                  selected: filter == _filter,
                  onTap: () => setState(() => _filter = filter),
                ),
            ],
          ),
        ),
      if (applicants.isEmpty)
        const ClubNote('신청하면 여기에 보여요.')
      else if (shown.isEmpty)
        ClubNote(
          _filter == PaymentFilter.waiting ? '모두 확인했어요. 새로 캡처를 올리면 여기에 보여요.' : '여기에 해당하는 사람이 없어요. 다른 상태를 골라 보세요.',
        ),
      for (final it in shown)
        ClubTapRow(
          title: it.name,
          about: [
            [applicantWhen(it), if (isCash(it, found)) '캡처 없음'].join(' · '),
            ?it.payment?.reason,
          ].join('\n'),
          lead: it.avatar == null ? const SizedBox(width: 40) : AvatarImage(it.avatar!, size: 40),
          tail: it.payment == null ? null : PaymentLabel(it.payment!.status),
          onTap: () =>
              context.push('/clubs/${widget.id}/events/${widget.eventId}/applications/${it.id}?state=${_filter.name}'),
        ),
    ];
  }
}

/// 누구에게 다시 알릴지 고른다. 참가비를 내지 않은 사람이면 true로, 답하지 않은 사람이면 false로 닫힌다.
class _RemindSheet extends StatelessWidget {
  const _RemindSheet({required this.found});

  final ClubEventApplicants found;

  @override
  Widget build(BuildContext context) {
    Widget row(String title, int count, DateTime? on, String about, {required bool toUnpaid}) {
      final isDone = isDoneToday(on);
      return ClubTapRow(
        title: '$title $count명',
        about: isDone
            ? '오늘 다시 알렸어요'
            : count == 0
            ? '알릴 사람이 없어요'
            : about,
        onTap: isDone || count == 0 ? null : () => Navigator.pop(context, toUnpaid),
      );
    }

    return ClubSheet(
      title: '누구에게 다시 알릴까요?',
      children: [
        if (found.form.fee != null)
          row('내지 않은 사람', unpaidCount(found.applicants), found.feeRemindedOn, '참가비와 보내는 기한을 알려요', toUnpaid: true),
        if (found.answerOpen) row('답하지 않은 사람', found.unanswered, found.remindedOn, '신청서를 써 달라고 알려요', toUnpaid: false),
      ],
    );
  }
}
