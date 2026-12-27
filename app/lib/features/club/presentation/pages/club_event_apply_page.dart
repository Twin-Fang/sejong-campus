import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_font.dart';
import '../../../../core/theme/app_space.dart';
import '../../../auth/presentation/keeps_draft.dart';
import '../../club_providers.dart';
import '../../domain/entities/club_activity.dart';
import '../../domain/entities/club_event_form.dart';
import '../club_labels.dart';
import '../providers/club_data_providers.dart';
import '../widgets/answers_draft.dart';
import '../widgets/club_form.dart';
import '../widgets/club_member_view.dart';
import '../widgets/club_parts.dart';
import '../widgets/fee_card.dart';
import '../widgets/photo_pick.dart';

/// 행사의 참석 신청서를 쓰거나 고친다.
class ClubEventApplyPage extends ConsumerWidget {
  const ClubEventApplyPage({super.key, required this.id, required this.eventId});

  final String id;
  final String eventId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = clubEventProvider((clubId: id, id: eventId));
    if (ref.watch(provider).value case final event? when event.form != null && event.answerOpen) {
      return _ApplyForm(clubId: id, event: event, form: event.form!);
    }
    return ClubMemberView(
      title: '참석 신청서',
      what: '신청서를',
      provider: provider,
      builder: (event, _) => [
        ClubHeading(event.name),
        ClubNote(
          event.canceled
              ? '취소한 행사예요.'
              : event.form == null
              ? '신청서 없이 참석을 받는 행사예요.'
              : '신청을 받는 시간이 끝났어요.',
        ),
      ],
    );
  }
}

class _ApplyForm extends ConsumerStatefulWidget {
  const _ApplyForm({required this.clubId, required this.event, required this.form});

  final String clubId;
  final ClubEvent event;
  final ClubEventForm form;

  @override
  ConsumerState<_ApplyForm> createState() => _ApplyFormState();
}

class _ApplyFormState extends ConsumerState<_ApplyForm>
    with KeepsDraft<_ApplyForm, Map<String, Object?>>, ClubDraft<_ApplyForm> {
  // 저장한 뒤 행사를 다시 받아도 쓰던 화면이 바뀌지 않게 처음 값을 둔다
  late final bool _edits = widget.event.isApplied;
  late final ClubPayment? _payment = widget.event.myApplication?.payment;
  late final _answers = AnswersDraft(widget.form.questions, widget.event.myApplication?.answers ?? const {});
  late String? _receiptId = _payment?.receiptId;

  @override
  String get draftName => 'club-event-form ${widget.event.id}';

  @override
  Map<String, Object?> get draft => {'answers': _answers.values, 'receiptId': _receiptId};

  @override
  set draft(Map<String, Object?> kept) {
    _answers.restore(kept['answers']! as Map<String, Object?>);
    _receiptId = kept['receiptId'] as String?;
  }

  @override
  void dispose() {
    _answers.dispose();
    super.dispose();
  }

  Future<String?> _send() async {
    await ref
        .read(clubEventFormRepositoryProvider)
        .send(widget.clubId, widget.event.id, _answers.values, receiptId: _receiptId, edits: _edits);
    refreshActivity(ref);
    ref.invalidate(clubEventProvider((clubId: widget.clubId, id: widget.event.id)));
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.event, fee = widget.form.fee, host = event.clubs.first.name;
    final textTheme = Theme.of(context).textTheme;
    final isPaid = _payment?.status == ClubPaymentStatus.paid, missing = _answers.missing;
    return ClubForm(
      title: _edits ? '신청서 고치기' : '참석 신청서',
      submitLabel: _edits ? '고친 신청서 저장하기' : '신청하기',
      doneMessage: _edits ? '신청서를 고쳤어요' : '신청했어요',
      isDirty: isDirty,
      isReady: missing == 0,
      leaveTitle: _edits ? '저장하지 않고 나갈까요?' : '신청하지 않고 나갈까요?',
      leaveMessage: _edits ? '고친 답이 사라져요.' : '적은 답이 사라져요.',
      onSubmit: _send,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(header: true, child: Text(keepWords(event.name), style: textTheme.headlineMedium)),
            ClubNote([eventTimeText(event), ?event.place].join(' · ')),
            ClubNote('신청하면 $host 운영진에게 학번, 이름, 학과, 학년과 답이 함께 보여요.'),
            if (fee != null) ...[
              const ClubHeading('참가비'),
              if (isPaid)
                const ClubNote('참가비를 냈어요.')
              else ...[
                FeeCard(fee),
                if (fee.receipt) ...[
                  const SizedBox(height: AppSpace.s12),
                  Text.rich(
                    TextSpan(
                      text: '송금 캡처',
                      style: textTheme.bodyLarge?.copyWith(fontWeight: AppFont.bold),
                      children: [TextSpan(text: '  나중에 올려도 돼요', style: textTheme.bodyMedium)],
                    ),
                  ),
                  const SizedBox(height: AppSpace.s8),
                  PhotoPick(
                    label: '송금 캡처',
                    isReceipt: true,
                    fileId: _receiptId,
                    onChanged: (id) => setState(() => _receiptId = id),
                  ),
                ],
                const SizedBox(height: AppSpace.s8),
                FeeNotice(clubName: host, receipt: fee.receipt),
              ],
            ],
            if (widget.form.questions.isNotEmpty) const ClubHeading('질문'),
          ],
        ),
        for (final question in widget.form.questions)
          AnswerField(question: question, answers: _answers, onChanged: redraw),
        if (missing > 0) ClubNote('꼭 답할 질문이 $missing개 남았어요'),
      ],
    );
  }
}
