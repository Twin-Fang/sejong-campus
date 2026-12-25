import '../../../classroom/domain/entities/classroom.dart';

/// 학술정보원에서 예약하는 공간.
enum SpaceKind {
  study('스터디룸', floor: 4),
  lounge('S-Lounge', floor: 2);

  const SpaceKind(this.label, {required this.floor});

  final String label;
  final int floor;
}

/// freeUse는 예약 없이 쓰는 날(방학 중 S-Lounge)이다.
enum SpaceDayState { open, closed, freeUse }

/// 하루의 여는 시간. opens와 closes는 몇 시인지이고 open인 날에만 있다.
typedef SpaceDay = ({DateTime date, SpaceDayState state, bool vacation, int? opens, int? closes});

/// 예약하는 방 하나. free는 신청할 수 있는 한 시간짜리 칸이 시작하는 시다.
/// unread면 학교가 이 방의 화면을 주지 않아 비었는지 모른다.
typedef SpaceRoom = ({String id, String name, int minPeople, int maxPeople, Set<int> free, bool unread});

/// 신청하려는 방과 시간. hours는 1이나 2다.
typedef SpaceSlot = ({SpaceKind kind, SpaceRoom room, DateTime date, int start, int hours});

/// 함께 쓰는 사람. 다른 학생의 정보라 신청할 때만 보내고 이 기기에만 저장한다.
typedef Companion = ({String studentId, String name});

enum SpaceStatus { reserved, used, canceled, noShow }

/// 내 스터디룸이나 S-Lounge 예약 하나.
class SpaceReservation {
  const SpaceReservation({
    required this.id,
    required this.kind,
    required this.room,
    required this.date,
    required this.start,
    required this.end,
    required this.status,
    required this.cancelable,
  });

  /// 취소할 때 쓰는 학교의 예약번호. 읽지 못했으면 null이고 학술정보원에서 취소해야 한다.
  final String? id;
  final SpaceKind kind;
  final String room;
  final DateTime date;
  final String start;
  final String end;
  final SpaceStatus status;
  final bool cancelable;

  /// [now]는 서울 시각이다.
  bool isPast(DateTime now) => status != SpaceStatus.reserved || isSlotOver(date, end, now);
}

/// incomplete면 학교 내역에 읽지 못한 예약이 있다.
typedef MySpaces = ({List<SpaceReservation> reservations, bool incomplete});

final _studentId = RegExp(r'^\d{8}$');

/// 신청할 수 있으면 people에 보낼 사람이, 아니면 problem에 할 일이 들어 있다. 빈 줄은 없는 것으로 본다.
({List<Companion> people, String? problem}) checkCompanions(Iterable<Companion> rows, int minPeople) {
  final used = [
    for (final row in rows)
      if (row.studentId.isNotEmpty || row.name.trim().isNotEmpty) (studentId: row.studentId, name: row.name.trim()),
  ];
  final people = used.where((row) => _studentId.hasMatch(row.studentId) && row.name.isNotEmpty).toList();
  final need = minPeople - 1 - people.length;
  final String? problem;
  // 학번을 적는 동안에는 틀렸다고 하지 않는다. 이름까지 적었으면 알린다
  if (used.any((row) => row.name.isNotEmpty && !_studentId.hasMatch(row.studentId))) {
    problem = '학번 8자리를 확인해 주세요.';
  } else if (people.map((row) => row.studentId).toSet().length < people.length) {
    problem = '같은 학번이 두 번 들어 있어요. 한 명만 남겨 주세요.';
  } else if (need > 0) {
    problem = '$need명을 더 넣으면 신청할 수 있어요.';
  } else {
    problem = people.length < used.length ? '학번과 이름을 모두 적어 주세요.' : null;
  }
  return (people: people, problem: problem);
}
