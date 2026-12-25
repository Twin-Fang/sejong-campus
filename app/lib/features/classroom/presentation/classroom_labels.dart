import '../domain/entities/classroom.dart';

const _weekdays = ['월', '화', '수', '목', '금', '토', '일'];

String weekdayLabel(DateTime date) => _weekdays[date.weekday - 1];

String roomLabel(String building, String room) => room.isEmpty ? building : '$building $room호';

/// 12월 28일(월) 18:00~20:00
String slotLabel(ClassroomSlot slot) => timeLabel(slot.date, slot.start, slot.end);

String timeLabel(DateTime date, String start, String end) =>
    '${date.month}월 ${date.day}일(${weekdayLabel(date)}) $start~$end';

/// 사용허가서의 사용기간 칸에 적는 꼴: 12월 28일 18시 00분
String permitTime(DateTime date, String time) {
  final [hour, minute] = time.split(':');
  return '${date.month}월 ${date.day}일 $hour시 $minute분';
}
