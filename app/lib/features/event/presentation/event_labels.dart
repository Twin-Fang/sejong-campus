import '../../../core/errors/app_exception.dart';
import '../../../core/format.dart';
import '../../me/domain/entities/timetable.dart' show weekdayNames;
import '../../notice/presentation/notice_labels.dart';
import '../domain/entities/event.dart';

// 웹(web/lib/event.ts)과 같은 글이다. 기기 시각은 틀릴 수 있어 서버에 맞춘 지금([now])을 받는다.

int _daysFrom(DateTime now, DateTime at) => daysLeft(seoulTime(at), seoulTime(now));

/// "오늘 18:00", "내일 12:00", "1월 5일 (화) 18:00".
String atText(DateTime at, DateTime now) {
  final seoul = seoulTime(at);
  final day = switch (_daysFrom(now, at)) {
    0 => '오늘',
    1 => '내일',
    _ => '${monthDay(seoul)} (${weekdayNames[seoul.weekday % 7]})',
  };
  return '$day ${clockText(at)}';
}

/// 오늘이면 "18:00", 아니면 [atText]와 같다.
String shortAt(DateTime at, DateTime now) => _daysFrom(now, at) == 0 ? clockText(at) : atText(at, now);

/// "12월 28일 (월) 18:30 ~ 20:00".
String receiveText(EventTimes times, DateTime now) {
  final from = times.receiveStartsAt, to = times.receiveEndsAt;
  return '${atText(from, now)} ~ ${_daysFrom(from, to) == 0 ? clockText(to) : atText(to, now)}';
}

/// "00:04:12", "3일 02:11:05".
String leftText(Duration left) {
  final seconds = left.isNegative ? 0 : (left.inMilliseconds / 1000).ceil();
  final clock = [seconds ~/ 3600 % 24, seconds ~/ 60 % 60, seconds % 60].map((it) => '$it'.padLeft(2, '0')).join(':');
  final days = seconds ~/ 86400;
  return days > 0 ? '$days일 $clock' : clock;
}

/// "18:04:45".
String secondsText(DateTime at) => '${clockText(at)}:${'${at.second}'.padLeft(2, '0')}';

String peopleText(int count) => '${commaText(count)}명';

/// 학생이 보는 목록 한 줄. [isHot]이면 지금 할 일이 있어 앞의 말을 대표색으로 쓴다.
({String state, String about, bool isHot}) eventRowText(EventSummary event, DateTime now) {
  final EventSummary(:entry, :canceled, :times, :place) = event;
  final ended = !times.receiveEndsAt.isAfter(now);
  if (entry != null || canceled || ended) {
    final state = canceled
        ? '취소된 행사예요'
        : entry == null || (ended && entry.state != EntryState.received)
        ? '끝난 행사예요'
        : switch (entry.state) {
            EntryState.applied => '결과를 기다리고 있어요',
            EntryState.waiting => '다음 순번 ${entry.waitingOrder}번째예요',
            EntryState.won => '당첨됐어요',
            EntryState.received => '받았어요',
            EntryState.canceled => '신청을 취소했어요',
            EntryState.missed => '다음 순번에게 넘어갔어요',
            EntryState.excluded => '이번에는 받을 수 없어요',
          };
    return (
      state: state,
      about: '${atText(times.receiveStartsAt, now)} · $place',
      isHot: !canceled && !ended && entry?.state == EntryState.won,
    );
  }
  final opened = !times.opensAt.isAfter(now);
  return (
    state: opened ? '${atText(times.closesAt, now)}까지 신청받아요' : '${atText(times.opensAt, now)}에 열려요',
    about: hostText(event),
    isHot: opened || _daysFrom(now, times.opensAt) == 0,
  );
}

/// "총학생회 · 선착순 300명".
String hostText(EventSummary event) => '${event.hostName} · ${event.methodLabel} ${peopleText(event.capacity)}';

/// 운영진이 보는 행사의 지금 상태.
String stageText(EventSummary event, DateTime now) {
  final (:opensAt, :closesAt, :receiveStartsAt, :receiveEndsAt) = event.times;
  if (event.canceled) return '취소된 행사예요';
  if (!receiveEndsAt.isAfter(now)) return '끝난 행사예요';
  if (opensAt.isAfter(now)) return '${atText(opensAt, now)}에 열려요';
  if (!receiveStartsAt.isAfter(now)) return '나눠 주고 있어요 · ${shortAt(receiveEndsAt, now)}까지';
  return closesAt.isAfter(now)
      ? '신청받고 있어요 · ${shortAt(closesAt, now)}까지'
      : '신청을 마감했어요 · ${atText(receiveStartsAt, now)}부터 나눠 줘요';
}

/// 서버가 새 방식을 더해도 고를 수 있게, 모르는 방식은 언제 정하는지만 말한다.
String methodNote(EventMethod method) => switch (method.code) {
  'FIRST_COME' => '먼저 누른 순서로',
  'LOTTERY' => '신청받은 뒤 뽑기',
  _ => method.immediate ? '신청하면 바로 정하기' : '마감한 뒤 정하기',
};

/// "재학생", "재학생과 휴학생 · 컴퓨터공학과, 경영학부".
String audienceText(CampusEvent event) => [
  event.leaveAllowed ? '재학생과 휴학생' : '재학생',
  if (event.departments.isNotEmpty) event.departments.join(', '),
].join(' · ');

typedef StateText = ({String? small, String big, String? note, bool isHot});

StateText _say(String big, {String? small, String? note, bool isHot = false}) =>
    (small: small, big: big, note: note, isHot: isHot);

/// 내 신청의 지금 상태. 신청하지 않았거나 끝난 행사면 행사의 상태를 말한다.
StateText entryText(CampusEvent event, DateTime now) {
  final CampusEvent(:entry, :resultAt, :applicantCount, summary: EventSummary(:capacity, :times, :canceled)) = event;
  if (canceled) return _say('취소된 행사예요', note: entry == null ? null : '신청도 함께 취소했어요.');
  if (entry?.state == EntryState.received) {
    final at = entry!.receivedAt;
    return _say('잘 받았어요', small: at == null ? null : '${atText(at, now)}에 받았어요', note: '한 사람에 하나씩 받을 수 있어요.');
  }
  if (!times.receiveEndsAt.isAfter(now)) return _say('끝난 행사예요');
  switch (entry?.state) {
    case EntryState.applied:
      return resultAt != null && (times.closesAt.isAfter(now) || resultAt.isAfter(now))
          ? _say('결과를 기다리고 있어요', small: '신청했어요', note: '${shortAt(resultAt, now)}까지 알려 드려요.')
          : _say('받을 사람을 정하고 있어요', small: '신청했어요', note: '정하면 바로 알려 드려요.');
    case EntryState.waiting when resultAt != null:
      return _say(
        '이번에는 뽑히지 않았어요',
        small: applicantCount == null || applicantCount == 0
            ? null
            : '${peopleText(applicantCount)} 가운데 ${peopleText(applicantCount < capacity ? applicantCount : capacity)}을 뽑았어요',
        note: '다음 순번 ${entry!.waitingOrder}번째예요. 자리가 나면 알려 드려요.',
      );
    case EntryState.waiting:
      return _say(
        '다음 순번 ${entry!.waitingOrder}번째예요',
        small: '${peopleText(capacity)}이 모두 찼어요',
        note: '오지 않은 사람이 있으면 순서대로 알려 드려요. 알림을 받고 10분 안에 오면 받을 수 있어요.',
      );
    case EntryState.won:
      return _say(
        '${entry!.number}번째',
        small: '당첨됐어요',
        note: times.receiveStartsAt.isAfter(now) ? '${atText(times.receiveStartsAt, now)}부터 받을 수 있어요.' : '지금 받을 수 있어요.',
        isHot: true,
      );
    case EntryState.canceled:
      return _say('신청을 취소했어요', note: '한 번 취소한 행사에는 다시 신청할 수 없어요.');
    case EntryState.missed:
      return _say('다음 순번에게 넘어갔어요', note: '정한 시간까지 오지 않아 자리를 넘겼어요.');
    case EntryState.excluded:
      return _say('이번에는 받을 수 없어요');
    case EntryState.received || null:
      return _say('신청이 마감됐어요', small: '${atText(times.closesAt, now)}까지 신청받았어요');
  }
}

/// 명단에서 보이는 한 사람의 상태.
String personStateText(EntryState state) => switch (state) {
  EntryState.applied => '신청했어요',
  EntryState.waiting => '다음 순번',
  EntryState.won => '아직 안 옴',
  EntryState.received => '받았어요',
  EntryState.canceled => '취소했어요',
  EntryState.missed => '늦어서 넘겼어요',
  EntryState.excluded => '제외했어요',
};

/// "컴퓨터공학과 · 24학번".
String personAbout(EventPerson person) => [
  if (person.department.isNotEmpty) person.department,
  if (person.admissionYear.isNotEmpty) '${person.admissionYear}학번',
].join(' · ');

/// 없는 행사이거나 주소가 틀렸다.
bool isEventGone(Object? error) => error is AppException && (error.statusCode == 404 || error.statusCode == 400);
