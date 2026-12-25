import '../domain/entities/notice.dart';
import '../domain/entities/notice_detail.dart';

// 공지의 날짜를 화면 글로 바꾼다. 웹(web/lib/notice.ts, saves.ts, campus.ts)과 같은 글이다.

/// 지금의 서울 날짜와 시각. 서버가 마감과 행사를 서울 기준으로 주므로 기기의 시간대와 상관없이 이것으로 센다.
DateTime seoulNow() {
  final at = DateTime.now().toUtc().add(const Duration(hours: 9));
  return DateTime(at.year, at.month, at.day, at.hour, at.minute);
}

String monthDay(DateTime date) => '${date.month}월 ${date.day}일';

/// 지난 공지의 게시일: "2025년 3월 25일".
String pastDateLabel(DateTime date) => '${date.year}년 ${monthDay(date)}';

/// 오늘부터 [date]까지 남은 날.
int daysLeft(DateTime date, [DateTime? today]) {
  final now = today ?? seoulNow();
  return DateTime.utc(date.year, date.month, date.day).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
}

/// 기기의 시간대와 상관없는 서울 시각.
DateTime seoulTime(DateTime at) {
  final seoul = at.toUtc().add(const Duration(hours: 9));
  return DateTime(seoul.year, seoul.month, seoul.day, seoul.hour, seoul.minute);
}

bool isToday(DateTime at) => daysLeft(seoulTime(at)) == 0;

String dayText(DateTime at) => switch (daysLeft(seoulTime(at))) {
  0 => '오늘',
  1 => '내일',
  _ => monthDay(seoulTime(at)),
};

String clockText(DateTime at) {
  final seoul = seoulTime(at);
  return '${'${seoul.hour}'.padLeft(2, '0')}:${'${seoul.minute}'.padLeft(2, '0')}';
}

String whenText(DateTime at) => '${dayText(at)} ${clockText(at)}';

extension NoticeStatusLabel on NoticeStatus {
  String get label => switch (this) {
    NoticeStatus.current => '',
    NoticeStatus.expired => '마감됐어요',
    NoticeStatus.gone => '원문이 사라졌어요',
  };
}

/// "1월 2일부터 신청할 수 있어요".
String opensLabel(DateTime applyStart) => '${monthDay(applyStart)}부터 신청할 수 있어요';

/// 목록에서 지금 신청할 수 있는지. 상세와 같은 말을 하고, 신청 날짜를 모르면 null이다.
String? applyLabel(Notice notice) {
  final Notice(:status, :applyStart, :applyEnd) = notice;
  if (status != NoticeStatus.current) return status.label;
  if (applyStart != null && daysLeft(applyStart) > 0) return opensLabel(applyStart);
  return applyEnd == null ? null : '${monthDay(applyEnd)}까지 신청할 수 있어요';
}

/// "5일 남았어요", "오늘까지예요".
String leftLabel(DateTime? applyEnd) {
  if (applyEnd == null) return '마감일은 원문에 있어요';
  final left = daysLeft(applyEnd);
  return left < 0 ? '마감됐어요' : (left == 0 ? '오늘까지예요' : '$left일 남았어요');
}

/// "12월 20일 ~ 12월 28일 18:00", 한쪽만 있으면 "12월 20일부터", "12월 28일까지".
String periodLabel(DateTime? start, DateTime? end, [String? endTime]) {
  final last = end == null ? '' : '${monthDay(end)}${endTime == null ? '' : ' $endTime'}';
  if (start != null && end != null) return '${monthDay(start)} ~ $last';
  if (start != null) return '${monthDay(start)}부터';
  return end == null ? '' : '$last까지';
}

/// "1월 12일 ~ 1월 16일", 하루면 "12월 27일 10:00 ~ 17:00". 시각을 모르면 날짜만 적는다.
String eventLabel(NoticeEvent event) {
  String time(String iso) => event.timeKnown && iso.length > 10 ? iso.substring(11, 16) : '';
  String at(String iso) => '${monthDay(DateTime.parse(iso))} ${time(iso)}'.trim();
  final NoticeEvent(:start, :end) = event;
  if (end == null || end == start) return at(start);
  final last = end.substring(0, 10) == start.substring(0, 10) ? time(end) : at(end);
  return last.isEmpty ? at(start) : '${at(start)} ~ $last';
}

/// 저장 목록의 마감: "오늘까지", "12월 28일까지".
String dueLabel(DateTime? applyEnd) {
  if (applyEnd == null) return leftLabel(null);
  return switch (daysLeft(applyEnd)) {
    0 => '오늘까지',
    1 => '내일까지',
    _ => '${monthDay(applyEnd)}까지',
  };
}

/// 마감까지 몇 시간 남았는지. 지났거나 시각을 모르면 빈 글이다(없는 긴박감을 만들지 않는다).
String closesIn(String? applyEndTime) {
  if (applyEndTime == null) return '';
  final [hour, minute] = applyEndTime.split(':').map(int.parse).toList();
  final now = seoulNow();
  final left = (DateTime(now.year, now.month, now.day, hour, minute).difference(now).inSeconds / 3600).floor();
  if (left < 0) return '';
  return left == 0 ? '한 시간 안에 닫혀요' : '$left시간 뒤에 닫혀요';
}
