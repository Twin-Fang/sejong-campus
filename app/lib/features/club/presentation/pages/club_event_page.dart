import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/keep_words.dart';
import '../../../../core/theme/app_space.dart';
import '../../../../core/widgets/app_bottom_sheet.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/confirm_dialog.dart';
import '../../../../core/widgets/notice_toast.dart';
import '../../../notice/presentation/notice_labels.dart';
import '../../club_providers.dart';
import '../../domain/entities/club.dart';
import '../../domain/entities/club_activity.dart';
import '../../domain/repositories/club_activity_repository.dart';
import '../../domain/entities/club_event_form.dart';
import '../club_labels.dart';
import '../event_form_labels.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_form.dart' show leaveTo;
import '../widgets/club_member_view.dart';
import '../widgets/club_parts.dart';
import '../widgets/event_photo.dart';
import '../widgets/fee_card.dart';
import '../widgets/invite_clubs_sheet.dart';
import '../widgets/photo_pick.dart';
import '../widgets/recruit_answers.dart';

/// 행사 하나. 부원은 참석하는지 답하고, 운영진은 다른 동아리를 초대하고 답을 본다.
class ClubEventPage extends ConsumerStatefulWidget {
  const ClubEventPage({super.key, required this.id, required this.eventId});

  final String id;
  final String eventId;

  @override
  ConsumerState<ClubEventPage> createState() => _ClubEventPageState();
}

class _ClubEventPageState extends ConsumerState<ClubEventPage> with OneRequest {
  late final _provider = clubEventProvider((clubId: widget.id, id: widget.eventId));

  @override
  void initState() {
    super.initState();
    // 이 행사를 연 채로 참가비 알림을 눌러 또 열면, 앞서 받은 것이 남아 있어 다시 받는다
    if (ref.exists(_provider)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.invalidate(_provider);
      });
    }
  }

  ClubActivityRepository get _repository => ref.read(clubActivityRepositoryProvider);

  /// 처리하고 [done]을 알린 뒤 다시 받는다. [leaves]면 이 행사를 더 볼 수 없어 목록으로 나간다.
  Future<void> _act(Future<void> Function() action, String done, {bool leaves = false}) async {
    if (!await send(action) || !mounted) return;
    showNotice(context, done);
    refreshActivity(ref);
    leaves ? leaveTo(context, '/clubs/${widget.id}/events') : ref.invalidate(_provider);
  }

  Future<bool> _ask(String title, String message, String label) =>
      showConfirmDialog(context, title: title, message: message, confirmLabel: label);

  Future<void> _remind() async {
    int? reminded;
    await send(() async => reminded = await _repository.remind(widget.id, ClubActivity.events, widget.eventId));
    if (reminded == null || !mounted) return;
    showNotice(context, '$reminded명에게 다시 알렸어요');
    ref.invalidate(_provider);
  }

  Future<void> _cancel(ClubEvent event) async {
    final kept = event.review?.locked ?? false ? ' 신청서와 참가비 기록은 남아요.' : '';
    if (await _ask('행사를 취소할까요?', '함께하는 모든 동아리의 부원에게 취소했다고 알려요. 되돌릴 수 없어요.$kept', '행사 취소하기')) {
      await _act(() => _repository.cancelEvent(widget.id, widget.eventId), '행사를 취소했어요');
    }
  }

  Future<void> _delete(ClubEvent event) async {
    final review = event.review, hasForms = review != null && review.locked;
    if (hasForms) {
      final fee = event.form?.fee == null ? '' : '와 송금 캡처, 참가비 기록';
      final message = '신청서 ${review.applied}개$fee도 함께 지워요. 필요하면 먼저 엑셀로 받아 두세요.';
      if (!await _ask('신청서도 함께 지울까요?', message, '모두 지우기') || !mounted) return;
    }
    if (await _ask(hasForms ? '정말 지울까요?' : '이 행사를 지울까요?', '지우면 되돌릴 수 없어요.', '지우기')) {
      await _act(() => _repository.delete(widget.id, ClubActivity.events, widget.eventId), '행사를 지웠어요', leaves: true);
    }
  }

  /// 동아리가 행사에서 빠지면 어떻게 되는지. 신청서와 참가비 기록은 회계에 쓰므로 남는다.
  String _lostText(ClubEvent event) =>
      event.form == null ? '볼 수 없고 참석 답도 지워요.' : '볼 수 없어요. 이미 낸 신청서와 참가비 기록은 여는 동아리에 남아요.';

  Future<void> _removeClub(ClubEvent event, ClubEventClub club) async {
    if (await _ask('${club.name} 초대를 취소할까요?', '그 동아리의 부원은 이 행사를 ${_lostText(event)}', '빼기')) {
      await _act(() => _repository.removeEventClub(widget.id, widget.eventId, club.clubId), '행사에서 뺐어요');
    }
  }

  Future<void> _quit(ClubEvent event) async {
    if (await _ask('함께하지 않을까요?', '우리 동아리 부원은 이 행사를 ${_lostText(event)}', '함께하지 않기')) {
      await _act(
        () => _repository.answerInvitation(widget.id, widget.eventId, accepted: false),
        '함께하지 않는다고 알렸어요',
        leaves: true,
      );
    }
  }

  Future<void> _invite(ClubEvent event) async {
    final clubIds = await showAppBottomSheet<List<String>>(
      context,
      builder: (_) => InviteClubsSheet(
        // 거절한 곳은 다시 초대할 수 있다
        hidden: {
          for (final club in event.clubs)
            if (club.status != ClubEventStatus.declined) club.clubId,
        },
      ),
    );
    if (clubIds == null || !mounted) return;
    await _act(() => _repository.inviteClubs(widget.id, widget.eventId, clubIds), '초대했어요. 운영진에게 알렸어요.');
  }

  @override
  Widget build(BuildContext context) =>
      ClubMemberView(title: '행사', what: '행사를', provider: _provider, builder: _content);

  List<Widget> _content(ClubEvent event, MyClubs mine) {
    final textTheme = Theme.of(context).textTheme;
    final managed = mine.gradeIn(widget.id) != null, isLive = !event.canceled && !event.isOver;
    final hosting = managed && event.status == ClubEventStatus.host;
    return [
      Semantics(header: true, child: Text(keepWords(event.name), style: textTheme.headlineMedium)),
      if (event.canceled) const ClubHeading('취소한 행사예요', isHot: true),
      if (event.isApplied) ..._myPayment(event, event.myApplication!),
      const SizedBox(height: AppSpace.s8),
      ClubFact('언제', eventTimeText(event)),
      ClubFact('어디서', event.place),
      if (event.status != ClubEventStatus.host) ClubFact('여는 곳', event.clubs.first.name),
      if (event.answerable && event.answerUntil != null) ClubFact('답하는 기한', '${whenText(event.answerUntil!)}까지'),
      if (event.form?.fee case final fee?) ClubFact('참가비', wonText(fee.amount)),
      if (event.description case final description?)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
          child: Text(keepWords(description), style: textTheme.bodyLarge),
        ),
      if (managed && event.status == ClubEventStatus.pending && isLive) ..._invitation(event),
      if (event.isApplied)
        ..._myAnswers(event, event.myApplication!)
      else if (event.answerable && !event.canceled && event.status.isJoined)
        ...event.form == null ? _answer(event) : _formAnswer(event),
      if (event.counts case final counts?) ..._counts(event, counts),
      ..._clubs(event, hosting: hosting && isLive, managed: hosting),
      if (hosting && isLive) ...[
        const ClubHeading('다른 학생에게도 알릴까요?'),
        const ClubNote('이름, 때, 장소만 옮겨 적어요. 부원에게 쓴 내용은 옮기지 않아요.'),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
          child: AppButton(
            label: '학생 소식으로 알리기',
            onPressed: () => context.push('/student-news/new?club=${widget.id}&event=${widget.eventId}'),
          ),
        ),
      ],
      if (hosting)
        ClubButtons([
          if (isLive) ...[
            ('고치기', () => context.push('/clubs/${widget.id}/events/${widget.eventId}/edit')),
            ('행사 취소하기', isBusy ? null : () => _cancel(event)),
          ] else
            ('지우기', isBusy ? null : () => _delete(event)),
        ]),
      if (managed && event.status == ClubEventStatus.accepted && isLive)
        ClubButtons([('함께하지 않기', isBusy ? null : () => _quit(event))]),
    ];
  }

  List<Widget> _invitation(ClubEvent event) => [
    ClubHeading('${event.clubs.first.name}에서 함께 열자고 했어요'),
    const ClubNote('함께하면 우리 부원에게도 알리고 참석 답을 받아요.'),
    ClubPair([
      (label: '함께하지 않기', selected: false, onPressed: isBusy ? null : () => _quit(event)),
      (
        label: '함께하기',
        selected: true,
        onPressed: isBusy
            ? null
            : () => _act(() => _repository.answerInvitation(widget.id, widget.eventId, accepted: true), '함께한다고 알렸어요'),
      ),
    ]),
  ];

  /// 참석과 불참. 답을 받는 동안에는 언제든 바꿀 수 있다.
  List<Widget> _answer(ClubEvent event) {
    void pick({required bool attending}) => _act(
      () => _repository.answerEvent(widget.id, widget.eventId, attending: attending),
      attending ? '참석한다고 알렸어요' : '참석하지 않는다고 알렸어요',
    );
    final mine = event.myAttending, until = event.answerUntil;
    return [
      ClubHeading(switch (mine) {
        true => '참석한다고 답했어요',
        false => '참석하지 않는다고 답했어요',
        null => event.answerOpen ? '참석해요?' : '답을 받는 시간이 끝났어요',
      }),
      if (event.answerOpen) ...[
        ClubNote('${until == null ? '행사를 시작하기 전까지' : '${whenText(until)}까지'} 바꿀 수 있어요.'),
        ClubPair([
          (label: '참석할게요', selected: mine == true, onPressed: isBusy ? null : () => pick(attending: true)),
          (label: '참석하지 않아요', selected: mine == false, onPressed: isBusy ? null : () => pick(attending: false)),
        ]),
      ],
    ];
  }

  void _write() => context.push('/clubs/${widget.id}/events/${widget.eventId}/apply');

  /// 신청서로 참석을 받는 행사의 답. 신청하기 전에 보인다.
  List<Widget> _formAnswer(ClubEvent event) {
    final isAbsent = event.myAttending == false, until = '${whenText(event.answerUntil ?? event.startsAt)}까지';
    if (!event.answerOpen) return [ClubHeading(isAbsent ? '참석하지 않는다고 답했어요' : '신청을 받는 시간이 끝났어요')];
    // 운영진이 취소해 참가비를 낸 기록만 남아 있다
    final hasRecord = event.myApplication != null;
    return [
      ClubHeading(isAbsent ? '참석하지 않는다고 답했어요' : '참석해요?'),
      ClubNote(
        hasRecord ? '운영진이 신청을 취소했어요. 참가비를 낸 기록은 남아 있어서 다시 신청하면 이어져요.' : '$until ${isAbsent ? '바꿀' : '신청할'} 수 있어요.',
      ),
      ClubPair([
        if (!hasRecord)
          (
            label: '참석하지 않아요',
            selected: isAbsent,
            onPressed: isBusy
                ? null
                : () => _act(
                    () => _repository.answerEvent(widget.id, widget.eventId, attending: false),
                    '참석하지 않는다고 알렸어요',
                  ),
          ),
        (label: '신청서 쓰기', selected: !isAbsent, onPressed: _write),
      ]),
    ];
  }

  /// 내 참가비의 상태와, 아직 내지 않았으면 계좌와 캡처 올리기.
  List<Widget> _myPayment(ClubEvent event, MyEventApplication mine) {
    final fee = event.form?.fee, payment = mine.payment;
    final isOwed = payment?.status.isOwed ?? false;
    return [
      ClubHeading(didAgo(mine.submittedAt!, '신청했어요')),
      if (fee != null && payment != null && !(isOwed && event.canceled)) ...[
        PaymentCard(payment: payment, fee: fee),
        if (isOwed) FeeCard(fee),
        if (payment.receiptId case final receiptId?) ...[
          const SizedBox(height: AppSpace.s8),
          Align(
            alignment: Alignment.centerLeft,
            child: EventPhoto(photoKey: (applicant: null, fileId: receiptId), name: '내가 올린 송금 캡처', height: 180),
          ),
        ],
        if (isOwed && fee.receipt) ...[
          const SizedBox(height: AppSpace.s8),
          PhotoPick(
            label: '송금 캡처',
            action: payment.receiptId == null ? null : '캡처 다시 올리기',
            isReceipt: true,
            fileId: null,
            onChanged: (id) => _act(
              () => ref.read(clubEventFormRepositoryProvider).changeReceipt(widget.id, widget.eventId, id!),
              '캡처를 올렸어요',
            ),
          ),
          const SizedBox(height: AppSpace.s8),
          FeeNotice(clubName: event.clubs.first.name, receipt: true),
        ],
      ],
    ];
  }

  Future<void> _cancelMine(ClubEvent event) async {
    final erased = event.form?.fee?.receipt ?? false ? '쓴 답과 캡처를' : '쓴 답을';
    if (await _ask('신청을 취소할까요?', '$erased 지워요. 기한 안에 다시 신청할 수 있어요.', '신청 취소하기')) {
      await _act(() => ref.read(clubEventFormRepositoryProvider).cancel(widget.id, widget.eventId), '신청을 취소했어요');
    }
  }

  /// 내가 쓴 답과 고치기, 취소하기. 낸 참가비가 있으면 운영진이 취소한다.
  List<Widget> _myAnswers(ClubEvent event, MyEventApplication mine) {
    final questions = event.form?.questions ?? const [];
    final isPaid = mine.payment?.status == ClubPaymentStatus.paid;
    return [
      if (questions.isNotEmpty) ...[
        const ClubHeading('내가 쓴 답'),
        RecruitAnswers(toAnswered(questions, mine.answers), photoKeyOf: (fileId) => (applicant: null, fileId: fileId)),
      ],
      if (event.answerOpen) ...[
        ClubNote(
          '${whenText(event.answerUntil ?? event.startsAt)}까지 고치거나 취소할 수 있어요.${isPaid ? ' 참가비를 냈으면 운영진과 이야기한 뒤 취소할 수 있어요.' : ''}',
        ),
        ClubButtons([('신청서 고치기', _write), if (!isPaid) ('신청 취소하기', isBusy ? null : () => _cancelMine(event))]),
      ] else if (!event.canceled)
        const ClubNote('답을 받는 시간이 끝났어요. 바꿀 일이 있으면 운영진에게 알려 주세요.'),
    ];
  }

  List<Widget> _counts(ClubEvent event, ({int total, int attending, int absent}) counts) {
    final people = event.people;
    List<({ClubName person, String about})> names(List<ClubAttendee> rows) => [
      for (final row in rows) (person: row.person, about: event.isTogether ? row.clubName : ''),
    ];
    return [
      ClubHeading('${counts.attending}명이 ${event.form == null ? '참석해요' : '신청했어요'}'),
      ClubNote('참석하지 않는 사람 ${counts.absent}명 · 답하지 않은 사람 ${counts.total - counts.attending - counts.absent}명'),
      if (event.review case final review?) ...[
        if (review.waiting > 0) ClubNote('참가비 확인 전 ${review.waiting}명'),
        if (review.locked)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
            child: AppButton(
              label: '신청한 사람 보기',
              onPressed: () => context.push('/clubs/${widget.id}/events/${widget.eventId}/applications'),
            ),
          ),
      ],
      if (people != null) ...[
        ClubNames(title: event.form == null ? '참석하는 사람' : '신청한 사람', people: names(people.attending)),
        ClubNames(title: '참석하지 않는 사람', people: names(people.absent)),
        ClubNames(title: '답하지 않은 사람', people: names(people.unanswered)),
        if (event.answerOpen && people.unanswered.isNotEmpty)
          ClubButtons([remindButton(people.unanswered.length, event.remindedOn, isBusy ? null : _remind)]),
      ],
    ];
  }

  /// 함께하는 동아리. 여는 동아리의 운영진은 초대하고 뺄 수 있다([hosting]).
  List<Widget> _clubs(ClubEvent event, {required bool hosting, required bool managed}) => [
    if (event.clubs.length > 1 || managed) ...[
      const ClubHeading('함께하는 동아리'),
      if (event.clubs.length < 2)
        const ClubNote('다른 동아리를 초대하면 함께 여는 행사가 돼요. 초대를 받아들인 동아리의 부원도 보고 답할 수 있어요.')
      else
        for (final club in event.clubs)
          ClubTapRow(
            title: club.name,
            about: [club.status.label, if (club.attending case final count?) '$count명 참석'].join(' · '),
            onTap: () => context.push('/clubs/${club.clubId}'),
            trailing: hosting && const {ClubEventStatus.pending, ClubEventStatus.accepted}.contains(club.status)
                ? Semantics(
                    button: true,
                    label: '${club.name} 빼기',
                    excludeSemantics: true,
                    onTap: () => _removeClub(event, club),
                    child: AppButton(
                      label: '빼기',
                      neutral: true,
                      compact: true,
                      onPressed: isBusy ? null : () => _removeClub(event, club),
                    ),
                  )
                : null,
          ),
      if (hosting) ClubButtons([('동아리 초대하기', isBusy ? null : () => _invite(event))]),
    ],
  ];
}
