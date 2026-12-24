/// 미션의 상태. 서버가 정한다.
enum MissionState { todo, ready, claimed, ended, soldOut }

/// 미션 하나. [method]("LINK", "CODE"), [url], [endsAt]은 이벤트에만 있다.
typedef Mission = ({
  String id,
  String title,
  String description,
  int amount,
  MissionState state,
  String? method,
  String? url,
  DateTime? endsAt,
});

/// 연속 출석의 고비 하나.
typedef Milestone = ({int day, int amount, MissionState state});

/// 오늘의 미션 현황. [cycleDay]는 30일 주기 안의 날이고 [claimable]은 받을 수 있는 크레딧이다.
typedef MissionBoard = ({
  int claimable,
  int streakDays,
  int cycleDay,
  List<Milestone> milestones,
  List<Mission> daily,
  List<Mission> once,
  List<Mission> events,
});
