/// 미션의 상태. 서버가 정한다.
enum MissionState { todo, ready, claimed, ended, soldOut }

/// 미션 하나.
typedef Mission = ({String id, String title, String description, int amount, MissionState state});

/// 연속 출석의 고비 하나.
typedef Milestone = ({int day, int amount, MissionState state});

/// 오늘의 미션 현황. [events]는 크레딧 이벤트이고, 참여는 이벤트 화면에서 하고 여기에서는 한 번에 받기만 한다.
/// [cycleDay]는 30일 주기 안의 날이고 [claimable]은 받을 수 있는 크레딧이다.
typedef MissionBoard = ({
  int claimable,
  int streakDays,
  int cycleDay,
  List<Milestone> milestones,
  List<Mission> daily,
  List<Mission> once,
  List<Mission> events,
});
