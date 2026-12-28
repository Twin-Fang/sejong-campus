import '../../../auth/domain/entities/avatar.dart';

const slotMinutes = 30;
const dayMinutes = 24 * 60;

/// 서버(MeetRequest)의 한도와 같다.
const maxMeetName = 30;
const maxMeetDays = 14;

/// 하루 안의 시간. 날짜는 "2027-01-04", 시각은 "14:00" 꼴의 한국 시간이고 끝은 "24:00"일 수 있다.
typedef MeetTime = ({String date, String startTime, String endTime});

/// 되는 시간을 칠하는 표. 한 칸은 30분이고 시작하는 때("2027-01-04T14:00")로 가리킨다.
class MeetTable {
  const MeetTable({required this.dates, required this.startTime, required this.endTime});

  /// 이른 날부터다. 띄엄띄엄 있을 수 있다.
  final List<String> dates;
  final String startTime;
  final String endTime;

  /// 하루의 칸이 시작하는 분.
  List<int> get rows => [
    for (var minute = minuteOf(startTime); minute < minuteOf(endTime); minute += slotMinutes) minute,
  ];

  List<String> get slots => [
    for (final date in dates)
      for (final minute in rows) slotOf(date, minute),
  ];

  bool contains(MeetTime time) =>
      dates.contains(time.date) && time.startTime.compareTo(startTime) >= 0 && time.endTime.compareTo(endTime) <= 0;
}

int minuteOf(String time) => int.parse(time.substring(0, 2)) * 60 + int.parse(time.substring(3, 5));

String timeOf(int minute) => '${'${minute ~/ 60}'.padLeft(2, '0')}:${'${minute % 60}'.padLeft(2, '0')}';

String slotOf(String date, int minute) => '${date}T${timeOf(minute)}';

/// 정하거나 고른 시간이 차지하는 칸.
List<String> slotsIn(MeetTime time) =>
    MeetTable(dates: [time.date], startTime: time.startTime, endTime: time.endTime).slots;

/// 목록의 한 줄.
class MeetSummary {
  const MeetSummary({
    required this.id,
    required this.name,
    required this.creatorName,
    required this.dates,
    required this.participantCount,
    required this.respondedCount,
    required this.responded,
    required this.confirmed,
  });

  final String id;
  final String name;
  final String creatorName;
  final List<String> dates;
  final int participantCount;
  final int respondedCount;

  /// 내가 시간을 골랐는지.
  final bool responded;

  /// 정한 시간. 정하기 전이면 null이다.
  final MeetTime? confirmed;
}

/// 내가 만든 방과 참여한 방. 새것부터다.
typedef Meets = ({List<MeetSummary> created, List<MeetSummary> joined});

class MeetParticipant {
  const MeetParticipant({
    required this.memberId,
    required this.name,
    required this.avatar,
    required this.isMe,
    required this.responded,
    required this.slots,
  });

  final String memberId;
  final String name;
  final ProfileFace avatar;
  final bool isMe;

  /// 거짓이면 아직 고르지 않았고, 참인데 [slots]가 비어 있으면 되는 시간이 없다.
  final bool responded;
  final Set<String> slots;

  bool canMeet(Iterable<String> range) => slots.containsAll(range);
}

typedef MeetRecommendation = ({MeetTime time, int count});

/// 약속 방 하나.
class Meet {
  const Meet({
    required this.id,
    required this.name,
    required this.isCreator,
    required this.table,
    required this.invitePath,
    required this.confirmed,
    required this.participants,
    required this.busySlots,
    required this.recommendations,
  });

  final String id;
  final String name;

  /// 내가 만들었다. 고치기, 정하기, 지우기를 할 수 있다.
  final bool isCreator;
  final MeetTable table;

  /// 초대 링크에서 웹 주소 뒤에 붙는 것.
  final String invitePath;
  final MeetTime? confirmed;
  final List<MeetParticipant> participants;

  /// 내 수업과 겹치는 칸. 나에게만 온다.
  final Set<String> busySlots;

  /// 많은 사람이 되는 것부터 다섯 개까지다.
  final List<MeetRecommendation> recommendations;

  MeetParticipant? get me => participants.where((one) => one.isMe).firstOrNull;
}

/// 초대 링크를 연 학생에게 보이는 약속. [meetId]는 이미 들어가 있을 때만 있다.
typedef MeetInvitation = ({String name, String creatorName, int participantCount, String? meetId});
