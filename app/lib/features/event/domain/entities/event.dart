import '../../../auth/domain/entities/avatar.dart';

/// 내 신청의 상태. [applied]는 아직 정하지 않은 것, [missed]는 늦어서 다음 순번에게 넘어간 것, [excluded]는 뺀 것이다.
enum EntryState { applied, waiting, won, received, canceled, missed, excluded }

/// [waitingOrder]는 다음 순번에서 몇 번째인지, [receiveBy]는 이때까지 오지 않으면 다음 순번에게 넘어갈 수 있다는 뜻이다.
typedef MyEntry = ({EntryState state, int number, int? waitingOrder, DateTime? receiveBy, DateTime? receivedAt});

/// 행사를 올릴 수 있는 동아리나 단체. [type]은 서버(EventHostType)의 이름이다.
typedef EventHost = ({String type, String id, String name});

/// 정하는 방식. [immediate]면 신청하는 순간 정한다. 새 방식이 늘 수 있어 [code]를 나열하지 않는다.
typedef EventMethod = ({String code, String label, bool immediate});

/// [hosts]가 비어 있으면 행사를 올릴 수 없는 학생이다.
typedef EventOptions = ({List<EventHost> hosts, List<EventMethod> methods});

typedef EventTimes = ({DateTime opensAt, DateTime closesAt, DateTime receiveStartsAt, DateTime receiveEndsAt});

class EventSummary {
  const EventSummary({
    required this.id,
    required this.hostName,
    required this.name,
    required this.method,
    required this.methodLabel,
    required this.capacity,
    required this.place,
    required this.times,
    required this.canceled,
    this.entry,
  });

  final String id;
  final String hostName;
  final String name;
  final String method;
  final String methodLabel;
  final int capacity;
  final String place;
  final EventTimes times;
  final bool canceled;

  /// 내가 신청했을 때만 있다.
  final MyEntry? entry;
}

/// 신청할 수 있는 학생인지. [ok]가 아니면 재학 상태나 학과가 맞지 않는다.
enum Eligibility { ok, enrollment, department }

/// 행사 하나와 내 신청.
class CampusEvent {
  const CampusEvent({
    required this.summary,
    required this.serverTime,
    required this.host,
    required this.leaveAllowed,
    required this.departments,
    required this.eligibility,
    required this.alarm,
    this.entry,
    this.description,
    this.lateMinutes,
    this.receiveBy,
    this.resultAt,
    this.applicantCount,
  });

  final EventSummary summary;

  /// 이것으로 화면의 시계를 맞춘다.
  final DateTime serverTime;
  final ({String type, String id}) host;

  /// 휴학생도 신청할 수 있는지.
  final bool leaveAllowed;

  /// 비어 있으면 모든 학과다.
  final List<String> departments;
  final Eligibility eligibility;

  /// 여는 알림을 받기로 했는지.
  final bool alarm;
  final MyEntry? entry;
  final String? description;
  final int? lateMinutes;

  /// 지금 당첨되면 이때까지 와야 한다. 정하지 않았으면 null이다.
  final DateTime? receiveBy;

  /// 결과를 알리기로 한 때. 신청하는 순간 정하는 방식이면 null이다.
  final DateTime? resultAt;
  final int? applicantCount;

  CampusEvent withEntry(MyEntry entry) => CampusEvent(
    summary: summary,
    serverTime: serverTime,
    host: host,
    leaveAllowed: leaveAllowed,
    departments: departments,
    eligibility: eligibility,
    alarm: alarm,
    entry: entry,
    description: description,
    lateMinutes: lateMinutes,
    receiveBy: receiveBy,
    resultAt: resultAt,
    applicantCount: applicantCount,
  );
}

typedef Events = ({DateTime serverTime, List<EventSummary> available, List<EventSummary> mine});

/// 신청한 결과. 전에 신청한 사람이면 [state]가 비어 있다.
typedef EntryResult = ({EntryState? state, int number, int? waitingOrder});

/// 현장에서 보일 QR. [life]가 지나면 쓸 수 없다.
typedef EventTicket = ({String code, Duration life, String name, String department});

/// 올리거나 고칠 때 보내는 것.
typedef EventInput = ({
  ({String type, String id}) host,
  String name,
  String? description,
  String place,
  int capacity,
  String method,
  EventTimes times,
  int? lateMinutes,
  bool leaveAllowed,
  List<String> departments,
});

/// 운영진이 보는 신청 현황. [late]는 당첨됐지만 늦은 사람, [openSeats]는 취소해서 빈 자리,
/// [passable]은 지금 넘기면 새로 당첨되는 사람 수다.
typedef EventStatus = ({
  DateTime serverTime,
  EventSummary event,
  int applied,
  int received,
  int notArrived,
  int waiting,
  int late,
  int openSeats,
  int passable,
});

/// 명단의 한 사람. [id]는 회원이 아니라 신청이다.
typedef EventPerson = ({
  String id,
  String name,
  String department,
  String admissionYear,
  ProfileFace avatar,
  int number,
  EntryState state,
  DateTime? receivedAt,
});

/// 현장에서 확인한 결과. [alreadyReceived]면 전에 받은 사람이다.
typedef EventCheckIn = ({bool alreadyReceived, EventPerson person, int received, int capacity});

/// 한 쪽씩 받는 목록.
typedef Paged<T> = ({List<T> rows, bool hasMore});
