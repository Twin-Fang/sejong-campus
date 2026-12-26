/// 서버의 GameType. [spinning]은 화면에서 결과가 나올 때까지 움직이는 시간이다.
enum GameType {
  lunch('점심 메뉴 추천', '점심 메뉴', '오늘 먹을 것을 하나 골라 줘요', '돌리기', '다시 돌리기', Duration(milliseconds: 3000)),
  ladder('사다리 타기', '사다리', '사람과 결과를 적고 타요', '사다리 타기', '다시 타기', Duration(milliseconds: 3900)),
  wheel('룰렛', '룰렛', '항목을 적고 돌려요', '돌리기', '다시 돌리기', Duration(milliseconds: 4600));

  const GameType(this.label, this.short, this.about, this.run, this.again, this.spinning);

  final String label;
  final String short;
  final String about;

  /// 돌리는 버튼의 이름. [again]은 두 번째부터다.
  final String run;
  final String again;
  final Duration spinning;

  /// 서버의 값.
  String get code => name.toUpperCase();

  /// 이 버전의 앱이 모르는 게임이면 null이다.
  static GameType? of(Object? code) => values.where((it) => it.code == code || it.name == code).firstOrNull;
}

/// 판에 보이는 음식. [detail]은 종류나 식당이다. [imageUrl], [art], [tone] 색의 뚜껑 덮은 접시 차례로 그린다.
typedef Food = ({String name, String detail, String? art, String? imageUrl, int tone});

/// 고르는 음식의 묶음. 음식 종류이거나 교내 식당이다.
typedef FoodGroup = ({String key, String name, List<Food> foods});

/// 룰렛의 항목. [weight]는 1~9이고 클수록 자주 나온다.
typedef WheelItem = ({String name, int weight});

/// 사다리의 가로줄. [column]과 그 오른쪽 칸을 잇는다. [row]는 위에서부터 0~8이다.
typedef Rung = ({int row, int column});

/// 어디에서 고르고 무엇을 뺐는지. [excludedNames]는 하나씩 뺀 음식의 이름이다.
typedef LunchSetup = ({bool cafeteria, List<String> excludedCategoryIds, List<String> excludedNames});

/// 방장이 고른 것. 게임을 바꿔도 다른 게임에서 고른 것이 남게 셋을 함께 담는다.
/// [people]이면 룰렛을 방에 있는 사람으로, 아니면 [items]로 돌린다.
typedef GameSetup = ({LunchSetup lunch, List<String> outcomes, bool people, List<WheelItem> items});

/// 정해진 결과. 화면은 이 결과까지 움직여 보일 뿐이다. [detail]은 음식의 종류나 사다리의 결과이고 룰렛이면 비어 있다.
sealed class GameResult {
  const GameResult(this.title, this.detail);

  final String title;
  final String detail;
}

/// 차례로 도는 음식([reel])과 멈출 자리([index]).
class LunchResult extends GameResult {
  const LunchResult(super.title, super.detail, {required this.reel, required this.index});

  final List<Food> reel;
  final int index;
}

/// [outcomes]는 아래에 놓인 순서이고, [ends]는 사람마다 도착한 자리다.
class LadderResult extends GameResult {
  const LadderResult(
    super.title,
    super.detail, {
    required this.names,
    required this.rungs,
    required this.outcomes,
    required this.ends,
  });

  final List<String> names;
  final List<Rung> rungs;
  final List<String> outcomes;
  final List<int> ends;

  String outcomeOf(int person) => outcomes[ends[person]];
}

/// [at]은 멈춘 칸 안의 자리(0~1)다.
class WheelResult extends GameResult {
  const WheelResult(super.title, super.detail, {required this.items, required this.index, required this.at});

  final List<WheelItem> items;
  final int index;
  final double at;
}

/// 방에서 돌린 것 하나. [startsAt] 전에는 방장에게도 [result]가 오지 않는다.
typedef Spin = ({int number, GameType game, DateTime startsAt, DateTime endsAt, GameResult? result});

/// 방에 있는 사람. [name]은 방에서 쓰는 이름이다.
typedef Player = ({String id, String name, bool isHost, bool isMe});

typedef PastResult = ({int number, GameType game, String title, String detail});

/// 같이 하는 방. 바뀔 때마다 [version]이 커진다.
class GameRoom {
  const GameRoom({
    required this.id,
    required this.game,
    required this.version,
    required this.isClosed,
    required this.isJoined,
    required this.isHost,
    required this.watcherCount,
    required this.players,
    required this.spinCount,
    required this.history,
    required this.now,
    this.code,
    this.name = '',
    this.setup,
    this.closeReason,
    this.spin,
  });

  final String id;

  /// 들어온 학생에게만 온다.
  final String? code;
  final String name;
  final GameType game;
  final int version;
  final bool isClosed;

  /// 닫은 까닭. 방장에게만 온다.
  final String? closeReason;
  final bool isJoined;
  final bool isHost;
  final int watcherCount;
  final List<Player> players;

  /// 닫힌 방이면 null이다.
  final GameSetup? setup;
  final int spinCount;

  /// 지금 보일 결과. 아직 없거나 고른 것을 바꿨으면 null이다.
  final Spin? spin;

  /// 나중 것부터다. 지금 움직이고 있는 것도 들어 있다.
  final List<PastResult> history;

  /// 서버의 시각.
  final DateTime now;
}

typedef GamePulse = ({int version, bool isClosed, int watcherCount});

/// 채팅방에 보낸 미니게임. [number]가 null이면 방을, 아니면 그 번째 결과를 보낸 것이다.
typedef SharedGame = ({String roomId, GameType game, String name, int? number, String title, String detail});
