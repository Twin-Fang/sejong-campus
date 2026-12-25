/// 찾거나 예약하려는 날짜와 시간, 인원. 시각은 18:00 꼴이다.
typedef ClassroomSlot = ({DateTime date, String start, String end, int people});

/// 빌릴 수 있는 강의실 하나.
class Classroom {
  const Classroom({
    required this.id,
    required this.building,
    required this.room,
    required this.capacity,
    required this.autoConfirmed,
    this.remark,
  });

  final String id;
  final String building;
  final String room;
  final int capacity;

  /// 신청하자마자 확정된다. 거짓이면 학교가 확인한 뒤 확정된다.
  final bool autoConfirmed;

  /// 학교가 적어 둔 안내.
  final String? remark;
}

/// 신청할 때 학생이 적는 내용.
typedef ReservationForm = ({String purpose, String organization, String professor, String phone});

/// 내 강의실 예약. 사용허가서에 옮겨 적을 값이 모두 들어 있다.
class Reservation {
  const Reservation({
    required this.number,
    required this.confirmed,
    required this.building,
    required this.room,
    required this.slot,
    required this.form,
    required this.studentId,
    required this.name,
    required this.department,
  });

  final String number;
  final bool confirmed;
  final String building;
  final String room;
  final ClassroomSlot slot;
  final ReservationForm form;
  final String studentId;
  final String name;
  final String department;

  /// [now]는 서울 시각이다.
  bool isOver(DateTime now) => isSlotOver(slot.date, slot.end, now);
}

/// [date]의 [end](18:00)가 지났는지. [now]는 서울 시각이다.
bool isSlotOver(DateTime date, String end, DateTime now) {
  final [hour, minute] = end.split(':').map(int.parse).toList();
  return !DateTime(date.year, date.month, date.day, hour, minute).isAfter(now);
}

/// 지도에 있는 건물 가운데 강의실을 빌려주는 곳. 웹의 lib/classrooms.ts와 같다.
const classroomBuildings = {'집현관', '군자관', '광개토관', '이당관', '영실관', '충무관', '율곡관', '대양AI센터', '세종관'};

/// 학교가 강의실을 빌려 주는 07:00부터 23:00까지 30분 간격.
final classroomTimes = [
  for (var minutes = 7 * 60; minutes <= 23 * 60; minutes += 30)
    '${'${minutes ~/ 60}'.padLeft(2, '0')}:${'${minutes % 60}'.padLeft(2, '0')}',
];

/// 예약할 수 있는 날. 학교는 다음 날부터 받는다.
List<DateTime> bookableDays(DateTime now) => [for (var i = 1; i <= 28; i++) DateTime(now.year, now.month, now.day + i)];
