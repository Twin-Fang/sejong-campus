import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../club_providers.dart';
import '../../domain/entities/club.dart';
import '../../domain/entities/club_event_form.dart';
import '../../domain/repositories/club_event_form_repository.dart';
import '../event_form_labels.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_form.dart' show leaveTo;
import '../widgets/club_member_view.dart';
import '../widgets/club_parts.dart';
import '../widgets/club_sheet.dart';
import '../widgets/event_photo.dart';
import '../widgets/fee_card.dart';
import '../widgets/recruit_answers.dart';

/// 신청서 하나. 송금 캡처와 답을 함께 보고, 참가비를 표시하면 확인을 기다리는 다음 사람으로 넘어간다.
class ClubEventApplicantPage extends ConsumerStatefulWidget {
  const ClubEventApplicantPage({
    super.key,
    required this.id,
    required this.eventId,
    required this.applicantId,
    required this.filter,
  });

  final String id;
  final String eventId;
  final String applicantId;

  /// 목록에서 고른 상태. 앞사람과 다음 사람을 이 안에서 넘긴다.
  final PaymentFilter filter;

  @override
  ConsumerState<ClubEventApplicantPage> createState() => _ClubEventApplicantPageState();
}

class _ClubEventApplicantPageState extends ConsumerState<ClubEventApplicantPage> with OneRequest {
  late final _provider = clubEventApplicantsProvider((clubId: widget.id, id: widget.eventId));

  String get _list => '/clubs/${widget.id}/events/${widget.eventId}/applications';

  ClubEventFormRepository get _repository => ref.read(clubEventFormRepositoryProvider);

  void _open(ClubApplicant it) => context.pushReplacement('$_list/${it.id}?state=${widget.filter.name}');

  void _refresh() {
    ref.invalidate(_provider);
    ref.invalidate(clubEventProvider((clubId: widget.id, id: widget.eventId)));
  }

  /// 표시하고 [next]를 연다. 확인할 사람이 더 없으면 목록으로 돌아간다.
  Future<void> _mark(Future<void> Function() action, String done, ClubApplicant? next) async {
    if (!await send(action) || !mounted) return;
    showNotice(context, done);
    _refresh();
    next == null ? leaveTo(context, _list) : _open(next);
  }

  Future<void> _askAgain(ClubApplicant it, ClubApplicant? next) async {
    final reason = await showAppBottomSheet<String>(context, builder: (_) => _AgainSheet(name: it.name));
    if (reason == null || !mounted) return;
    await _mark(
      () => _repository.askReceiptAgain(widget.id, widget.eventId, it.id, reason),
      '${it.name} 님에게 다시 올려 달라고 알렸어요',
      next,
    );
  }

  Future<void> _undo(ClubApplicant it) async {
    if (!await send(() => _repository.undoPaid(widget.id, widget.eventId, it.id)) || !mounted) return;
    showNotice(context, '확인하기 전으로 돌렸어요');
    _refresh();
  }

  Future<void> _cancel(ClubApplicant it) async {
    final confirmed = await showConfirmDialog(
      context,
      title: '${it.name} 님의 신청을 취소할까요?',
      message: it.payment?.status == ClubPaymentStatus.paid
          ? '쓴 답을 지우고 본인에게 알려요. 참가비를 낸 기록과 캡처는 남아요.'
          : '쓴 답과 참가비 기록을 지우고 본인에게 알려요.',
      confirmLabel: '신청 취소하기',
    );
    if (!confirmed) return;
    await _mark(() => _repository.cancelApplicant(widget.id, widget.eventId, it.id), '신청을 취소했어요', null);
  }

  @override
  Widget build(BuildContext context) =>
      ClubMemberView(title: '신청서', what: '신청서를', provider: _provider, builder: _content);

  List<Widget> _content(ClubEventApplicants found, MyClubs mine) {
    final it = found.applicants.where((it) => it.id == widget.applicantId).firstOrNull;
    if (it == null) return const [ClubNote('신청서를 찾지 못했어요. 신청을 취소했을 수 있어요. 목록에서 다시 골라 주세요.')];
    final picked = found.form.fee == null ? found.applicants : widget.filter.pick(found.applicants);
    final queue = picked.contains(it) ? picked : found.applicants, at = queue.indexOf(it);
    final clubs = {for (final one in found.applicants) ?one.clubName};
    return [
      _Pager(
        position: '${at + 1} / ${queue.length}',
        onPrevious: at == 0 ? null : () => _open(queue[at - 1]),
        onNext: at == queue.length - 1 ? null : () => _open(queue[at + 1]),
      ),
      Semantics(header: true, child: Text(keepWords(it.name), style: Theme.of(context).textTheme.headlineMedium)),
      ClubNote(applicantAbout(it, together: clubs.length > 1)),
      if (it.payment case final payment?) ..._payment(found, it, payment, nextWaiting(queue, it.id)),
      if (it.submittedAt != null) ...[
        const ClubHeading('답'),
        if (found.form.questions.isEmpty) const ClubNote('질문 없이 받은 신청이에요.'),
        RecruitAnswers(toAnswered(found.form.questions, it.answers), photoKeyOf: (fileId) => _photoKey(it, fileId)),
        ClubButtons([('신청 취소하기', isBusy ? null : () => _cancel(it))]),
      ],
    ];
  }

  EventPhotoKey _photoKey(ClubApplicant it, String fileId) =>
      (applicant: (clubId: widget.id, eventId: widget.eventId, id: it.id), fileId: fileId);

  List<Widget> _payment(ClubEventApplicants found, ClubApplicant it, ClubPayment payment, ClubApplicant? next) {
    final textTheme = Theme.of(context).textTheme;
    final canAskAgain =
        payment.status == ClubPaymentStatus.waiting && it.state == ClubApplicantState.active && !found.canceled;
    return [
      Padding(
        padding: const EdgeInsets.only(top: AppSpace.s20, bottom: AppSpace.s8),
        child: MergeSemantics(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('참가비 ${wonText(payment.amount)} · ', style: textTheme.titleLarge),
              PaymentLabel(payment.status, style: textTheme.titleLarge),
            ],
          ),
        ),
      ),
      if (payment.reason case final reason?) ClubNote(reason),
      Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.all(AppSpace.s16),
        constraints: const BoxConstraints(minHeight: 120),
        decoration: BoxDecoration(
          color: context.colors.bgNeutralWeak,
          borderRadius: BorderRadius.circular(AppRadius.r4),
        ),
        child: payment.receiptId == null
            ? Text(keepWords(noReceiptText(it, found)), textAlign: TextAlign.center, style: textTheme.bodyMedium)
            : EventPhoto(
                photoKey: _photoKey(it, payment.receiptId!),
                name: '${it.name} 송금 캡처',
                // 표시하는 버튼이 캡처와 한 화면에 들어오게 한다
                height: MediaQuery.sizeOf(context).height * .42,
              ),
      ),
      const SizedBox(height: AppSpace.s8),
      if (payment.status == ClubPaymentStatus.paid)
        AppButton(label: '표시한 것 되돌리기', neutral: true, onPressed: isBusy ? null : () => _undo(it))
      else
        ClubPair([
          if (canAskAgain) (label: '다시 요청하기', selected: false, onPressed: isBusy ? null : () => _askAgain(it, next)),
          (
            label: '냈어요로 표시',
            selected: true,
            onPressed: isBusy
                ? null
                : () => _mark(
                    () => _repository.markPaid(widget.id, widget.eventId, it.id),
                    '${it.name} 님을 냈어요로 표시했어요',
                    next,
                  ),
          ),
        ]),
    ];
  }
}

/// 앞사람과 다음 사람으로 넘긴다.
class _Pager extends StatelessWidget {
  const _Pager({required this.position, required this.onPrevious, required this.onNext});

  final String position;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpace.s12),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpace.s8,
      children: [
        AppButton(label: '앞사람', neutral: true, compact: true, onPressed: onPrevious),
        Text(position, style: Theme.of(context).textTheme.bodyMedium),
        AppButton(label: '다음 사람', neutral: true, compact: true, onPressed: onNext),
      ],
    ),
  );
}

/// 캡처를 다시 올려야 하는 까닭을 고른다. 고른 까닭으로 닫힌다.
class _AgainSheet extends StatefulWidget {
  const _AgainSheet({required this.name});

  final String name;

  @override
  State<_AgainSheet> createState() => _AgainSheetState();
}

class _AgainSheetState extends State<_AgainSheet> {
  String _reason = receiptReasons.first;

  @override
  Widget build(BuildContext context) => ClubSheet(
    title: '왜 다시 올려야 해요?',
    about: '고른 까닭을 ${widget.name} 님에게 알려요.',
    actionLabel: '다시 요청하기',
    onAction: () => Navigator.pop(context, _reason),
    children: [
      for (final reason in receiptReasons)
        ClubChoice(label: reason, selected: reason == _reason, onTap: () => setState(() => _reason = reason)),
    ],
  );
}
