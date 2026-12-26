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
import '../club_labels.dart';
import '../providers/club_data_providers.dart';
import '../widgets/club_form.dart' show leaveTo;
import '../widgets/club_member_view.dart';
import '../widgets/club_parts.dart';
import '../widgets/invite_clubs_sheet.dart';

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

  Future<void> _cancel() async {
    if (await _ask('행사를 취소할까요?', '함께하는 모든 동아리의 부원에게 취소했다고 알려요. 되돌릴 수 없어요.', '행사 취소하기')) {
      await _act(() => _repository.cancelEvent(widget.id, widget.eventId), '행사를 취소했어요');
    }
  }

  Future<void> _delete() async {
    if (await _ask('이 행사를 지울까요?', '지우면 되돌릴 수 없어요.', '지우기')) {
      await _act(() => _repository.delete(widget.id, ClubActivity.events, widget.eventId), '행사를 지웠어요', leaves: true);
    }
  }

  Future<void> _removeClub(ClubEventClub club) async {
    if (await _ask('${club.name} 초대를 취소할까요?', '그 동아리의 부원은 이 행사를 볼 수 없고 참석 답도 지워요.', '빼기')) {
      await _act(() => _repository.removeEventClub(widget.id, widget.eventId, club.clubId), '행사에서 뺐어요');
    }
  }

  Future<void> _quit() async {
    if (await _ask('함께하지 않을까요?', '우리 동아리 부원은 이 행사를 볼 수 없고 참석 답도 지워요.', '함께하지 않기')) {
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
      const SizedBox(height: AppSpace.s8),
      ClubFact('언제', eventTimeText(event)),
      ClubFact('어디서', event.place),
      if (event.status != ClubEventStatus.host) ClubFact('여는 곳', event.clubs.first.name),
      if (event.answerable && event.answerUntil != null) ClubFact('답하는 기한', '${whenText(event.answerUntil!)}까지'),
      if (event.description case final description?)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s12),
          child: Text(keepWords(description), style: textTheme.bodyLarge),
        ),
      if (managed && event.status == ClubEventStatus.pending && isLive) ..._invitation(event),
      if (event.answerable && !event.canceled && event.status.isJoined) ..._answer(event),
      if (event.counts case final counts?) ..._counts(event, counts),
      ..._clubs(event, hosting: hosting && isLive, managed: hosting),
      if (hosting)
        ClubButtons([
          if (isLive) ...[
            ('고치기', () => context.push('/clubs/${widget.id}/events/${widget.eventId}/edit')),
            ('행사 취소하기', isBusy ? null : _cancel),
          ] else
            ('지우기', isBusy ? null : _delete),
        ]),
      if (managed && event.status == ClubEventStatus.accepted && isLive)
        ClubButtons([('함께하지 않기', isBusy ? null : _quit)]),
    ];
  }

  List<Widget> _invitation(ClubEvent event) => [
    ClubHeading('${event.clubs.first.name}에서 함께 열자고 했어요'),
    const ClubNote('함께하면 우리 부원에게도 알리고 참석 답을 받아요.'),
    ClubPair([
      (label: '함께하지 않기', selected: false, onPressed: isBusy ? null : _quit),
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

  List<Widget> _counts(ClubEvent event, ({int total, int attending, int absent}) counts) {
    final people = event.people;
    List<({ClubName person, String about})> names(List<ClubAttendee> rows) => [
      for (final row in rows) (person: row.person, about: event.isTogether ? row.clubName : ''),
    ];
    return [
      ClubHeading('${counts.attending}명이 참석해요'),
      ClubNote('참석하지 않는 사람 ${counts.absent}명 · 답하지 않은 사람 ${counts.total - counts.attending - counts.absent}명'),
      if (people != null) ...[
        ClubNames(title: '참석하는 사람', people: names(people.attending)),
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
                    onTap: () => _removeClub(club),
                    child: AppButton(
                      label: '빼기',
                      neutral: true,
                      compact: true,
                      onPressed: isBusy ? null : () => _removeClub(club),
                    ),
                  )
                : null,
          ),
      if (hosting) ClubButtons([('동아리 초대하기', isBusy ? null : () => _invite(event))]),
    ],
  ];
}
