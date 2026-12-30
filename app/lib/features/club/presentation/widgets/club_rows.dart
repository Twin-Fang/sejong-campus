import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../community/presentation/community_labels.dart';
import '../../domain/entities/club_activity.dart';
import '../club_labels.dart';
import 'club_parts.dart';

/// 목록과 첫머리가 함께 쓰는 공지 한 줄.
class ClubNoticeRow extends StatelessWidget {
  const ClubNoticeRow({super.key, required this.clubId, required this.notice, this.kind});

  final String clubId;
  final ClubNotice notice;

  /// 여러 가지를 섞어 보일 때 앞에 적는 이름.
  final String? kind;

  @override
  Widget build(BuildContext context) => ClubTapRow(
    title: notice.title,
    about: [
      ?kind,
      ago(notice.createdAt),
      if (notice.counts case final counts?) '${counts.total}명 중 ${counts.read}명이 읽었어요',
    ].join(' · '),
    state: notice.read ? '' : '새 공지',
    isTodo: true,
    onTap: () => context.push('/clubs/$clubId/notices/${notice.id}'),
  );
}

class ClubEventRow extends StatelessWidget {
  const ClubEventRow({super.key, required this.clubId, required this.event, this.kind});

  final String clubId;
  final ClubEvent event;

  /// 여러 가지를 섞어 보일 때 앞에 적는 이름.
  final String? kind;

  @override
  Widget build(BuildContext context) {
    final (:label, :isTodo) = eventState(event);
    return ClubTapRow(
      title: event.name,
      about: [
        ?kind,
        eventTimeText(event),
        ?event.place,
        if (event.clubs.length > 1 || event.status != ClubEventStatus.host) '${event.clubs.first.name}에서 열어요',
      ].join(' · '),
      state: label,
      isTodo: isTodo,
      onTap: () => context.push('/clubs/$clubId/events/${event.id}'),
    );
  }
}

class ClubPollRow extends StatelessWidget {
  const ClubPollRow({super.key, required this.clubId, required this.poll, this.kind});

  final String clubId;
  final ClubPoll poll;

  /// 여러 가지를 섞어 보일 때 앞에 적는 이름.
  final String? kind;

  @override
  Widget build(BuildContext context) => ClubTapRow(
    title: poll.question,
    about: '${kind == null ? '' : '$kind · '}${pollEndText(poll)} · ${poll.total}명 중 ${poll.answered}명이 답했어요',
    state: poll.closed || poll.isAnswered ? '' : '투표에 답해 주세요',
    isTodo: true,
    onTap: () => context.push('/clubs/$clubId/polls/${poll.id}'),
  );
}
