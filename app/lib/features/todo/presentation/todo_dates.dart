import '../../notice/presentation/notice_labels.dart';

// 할 일의 날짜와 반복. 웹(web/lib/todo.ts)과 같다.
// 날짜는 "2026-12-26" 꼴의 글자로 다루고, 기기의 시간대에 밀리지 않게 세계 표준시로 센다.

/// 달력의 줄 순서. 요일의 번호는 일요일이 0이다.
const weekdayLetters = ['일', '월', '화', '수', '목', '금', '토'];
const everyDay = {0, 1, 2, 3, 4, 5, 6};

/// 서버가 받는 첫날과 마지막 날.
const firstTodoDay = '2000-01-01';
const lastTodoDay = '2099-12-31';

DateTime _at(String day) => DateTime.parse('${day}T00:00:00Z');
String _day(DateTime at) => at.toIso8601String().substring(0, 10);

String seoulToday() => _day(seoulNow());

/// 고른 날짜를 할 일의 글자로 바꾼다.
String dayOf(DateTime date) => _day(date);

/// 주소에서 온 날짜가 진짜 날짜이고 서버가 받는 해인지.
bool isTodoDay(String? text) {
  if (text == null || !RegExp(r'^20\d{2}-\d{2}-\d{2}$').hasMatch(text)) return false;
  // 2월 30일은 3월로 넘어가 글자가 달라진다
  return _day(_at(text)) == text;
}

String addDays(String day, int count) => _day(_at(day).add(Duration(days: count)));

/// 옮겨 간 달에 그 날이 없으면 마지막 날이다.
String addMonths(String day, int count) {
  final at = _at(day);
  final last = DateTime.utc(at.year, at.month + count + 1, 0);
  return _day(DateTime.utc(last.year, last.month, at.day < last.day ? at.day : last.day));
}

String monthOf(String day) => day.substring(0, 7);

/// 일요일이 0인 요일의 번호.
int weekdayOf(String day) => _at(day).weekday % 7;

/// 그 날이 든 주. 일요일부터 7일이다.
List<String> weekOf(String day) {
  final sunday = addDays(day, -weekdayOf(day));
  return [for (var i = 0; i < 7; i++) addDays(sunday, i)];
}

/// 그 날이 든 달의 주들. 앞뒤 달의 날도 들어 있다.
List<List<String>> weeksOf(String day) {
  final month = monthOf(day);
  return [
    for (var week = weekOf('$month-01'); week.any((it) => monthOf(it) == month); week = weekOf(addDays(week.last, 1)))
      week,
  ];
}

final _firstSunday = _at(weekOf(firstTodoDay).first);

/// 달력을 옆으로 넘기는 장의 번호와 수. 서버가 받는 첫날이 든 주와 달이 0이다.
int weekIndexOf(String day) => _at(day).difference(_firstSunday).inDays ~/ 7;
int monthIndexOf(String day) {
  final at = _at(day);
  return (at.year - _at(firstTodoDay).year) * 12 + at.month - 1;
}

final weekPages = weekIndexOf(lastTodoDay) + 1;
final monthPages = monthIndexOf(lastTodoDay) + 1;

String weekPageDay(int index) => _day(_firstSunday.add(Duration(days: index * 7)));
String monthPageDay(int index) => addMonths(firstTodoDay, index);

/// "12월 26일".
String todoMonthDay(String day) => monthDay(_at(day));

/// "12월 26일 토요일".
String fullDayName(String day) => '${todoMonthDay(day)} ${weekdayLetters[weekdayOf(day)]}요일';

/// "12월 26일 (토)".
String shortDayName(String day) => '${todoMonthDay(day)} (${weekdayLetters[weekdayOf(day)]})';

/// 올해가 아니면 앞에 붙이는 "2027년 ".
String yearPrefix(String day, String today) =>
    day.substring(0, 4) == today.substring(0, 4) ? '' : '${day.substring(0, 4)}년 ';

/// "12월", 올해가 아니면 "2027년 1월".
String monthName(String day, String today) => '${yearPrefix(day, today)}${_at(day).month}월';

/// "매일", "월, 수, 금요일마다". 한 번만 하면 빈 글이다.
String repeatLabel(Set<int> days) => days.isEmpty
    ? ''
    : days.length == everyDay.length
    ? '매일'
    : '${[
        for (final day in [...days]..sort()) weekdayLetters[day],
      ].join(', ')}요일마다';

/// 저장한 할 일이 처음 보이는 날.
String firstDayOf(String date, Set<int> days) => days.isEmpty
    ? date
    : [for (var i = 0; i < 7; i++) addDays(date, i)].firstWhere((day) => days.contains(weekdayOf(day)));
