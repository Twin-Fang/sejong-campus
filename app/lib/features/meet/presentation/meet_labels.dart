import 'package:flutter/widgets.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/links/open_link.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../notice/presentation/notice_labels.dart';
import '../domain/entities/meet.dart';

// 웹(web/lib/meet.ts)과 같은 글이다.

const clockPath = 'M4 12a8 8 0 1 0 16 0a8 8 0 1 0-16 0M12 7.5V12l3 2';

/// 지금의 서울 시각. 약속의 칸과 같은 모양이라 글자로 견준다.
String seoulSlot() => seoulNow().toIso8601String().substring(0, 16);

/// "월".
String weekdayOf(String date) => '월화수목금토일'[DateTime.parse(date).weekday - 1];

/// "4일 (월)".
String shortDay(String date) => '${DateTime.parse(date).day}일 (${weekdayOf(date)})';

/// "1월 4일 (월)".
String fullDay(String date) => '${DateTime.parse(date).month}월 ${shortDay(date)}';

/// "1월 4일 (월) 14:00 ~ 17:00".
String meetTimeText(MeetTime time) => '${fullDay(time.date)} ${time.startTime} ~ ${time.endTime}';

/// "1월 4일 (월) ~ 8일 (금)".
String _datesText(List<String> dates) {
  final first = dates.first, last = dates.last;
  if (first == last) return fullDay(first);
  final sameMonth = first.substring(0, 7) == last.substring(0, 7);
  return '${fullDay(first)} ~ ${sameMonth ? shortDay(last) : fullDay(last)}';
}

String countText(int count, int total) => count == total
    ? '$total명 모두 돼요'
    : count > 0
    ? '$total명 중 $count명이 돼요'
    : '아직 되는 사람이 없어요';

/// 목록의 한 줄. [isTodo]면 내가 할 일이 남은 방이라 앞의 말을 대표색으로 쓴다.
({String state, String about, bool isTodo}) meetRowText(MeetSummary meet, {required bool mine}) {
  final now = seoulSlot();
  if (meet.confirmed case final time?) {
    final at = '${fullDay(time.date)} ${time.startTime}';
    return '${time.date}T${time.endTime}'.compareTo(now) <= 0
        ? (state: '지난 약속이에요', about: at, isTodo: false)
        : (state: '$at으로 정했어요', about: '${meet.participantCount}명 참여', isTodo: false);
  }
  final about = [_datesText(meet.dates), if (!mine) meet.creatorName].join(' · ');
  if (meet.dates.last.compareTo(now.substring(0, 10)) < 0) return (state: '고른 날짜가 지났어요', about: about, isTodo: false);
  if (!meet.responded) return (state: '아직 내 시간을 고르기 전이에요', about: about, isTodo: true);
  return mine
      ? (state: '${meet.respondedCount}명이 시간을 골랐어요', about: about, isTodo: true)
      : (state: '내 시간을 골랐어요', about: about, isTodo: false);
}

/// 채팅방에 보내거나 다른 앱에 공유하는 글.
String inviteText(Meet meet) => "'${meet.name}' 약속에 되는 시간을 골라 주세요.\n${webUrl(meet.invitePath)}";

/// 방이 없거나, 지워졌거나, 함께하지 않는 방이다.
bool isMeetGone(Object? error) => error is AppException && (error.statusCode == 404 || error.statusCode == 400);

/// 그사이 만든 사람이 날짜나 시간을 고쳤거나 시간을 정했다. 새로 불러오면 풀린다.
bool isMeetStale(Object error) =>
    error is AppException && const {'MEET_CHANGED', 'MEET_CONFIRMED'}.contains(error.reason);

/// 저장하지 않은 것이 있을 때 나가기 전에 묻는다.
Future<bool> askLeave(BuildContext context, {required String title, required String message}) =>
    showConfirmDialog(context, title: title, message: message, confirmLabel: '나가기');
