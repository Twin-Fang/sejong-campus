import 'dart:math';

import 'entities/game.dart';

// 웹의 lib/game.ts, 서버의 GameSetup과 같은 값이다
const pass = '통과';
const minChoices = 2;
const maxPeople = 8;
const maxItems = 12;
const maxWeight = 9;
const nameLength = 6;
const itemLength = 12;
const outcomeLength = 10;
const roomNameLength = 20;
const codeLength = 4;

const moneyNote = '금액이나 크레딧은 걸 수 없어요.';
const moneyFound = '금액이나 크레딧은 적을 수 없어요. 누가 살지만 정해 주세요.';

final _money = RegExp(r'\d[\d,.]*\s*(원|천|만|달러)|[십백천만억]\s*원|크레딧|크래딧|₩|\$');

/// 돈이나 크레딧을 걸지 못하게 금액으로 읽히는 글을 찾는다. 서버의 MoneyText와 같다.
bool isMoney(String text) => _money.hasMatch(_narrow(text));

/// 전각 글자(３만원, ＄)를 반각으로 바꾼다. 서버와 웹의 NFKC 가운데 금액에 쓰일 만한 것만 한다.
String _narrow(String text) => String.fromCharCodes([
  for (final rune in text.runes)
    if (rune >= 0xFF01 && rune <= 0xFF5E)
      rune - 0xFEE0
    else if (rune == 0xFFE6)
      0x20A9
    else if (rune == 0x3000)
      0x20
    else
      rune,
]);

/// 두 개 이상이고, 모두 적었고, 금액이 없다.
bool isUsable(List<String> texts) =>
    texts.length >= minChoices && texts.every((it) => it.trim().isNotEmpty && !isMoney(it));

/// 묶음에서 하나라도 고르고 있는지.
bool isGroupOn(FoodGroup group, LunchSetup lunch) => lunch.cafeteria
    ? group.foods.any((it) => !lunch.excludedNames.contains(it.name))
    : !lunch.excludedCategoryIds.contains(group.key);

List<Food> candidatesOf(List<FoodGroup> groups, LunchSetup lunch) => [
  for (final group in groups)
    if (isGroupOn(group, lunch))
      for (final food in group.foods)
        if (!lunch.excludedNames.contains(food.name)) food,
];

/// 묶음을 켜고 끈다. 식당은 번호가 없어서 그 식당의 메뉴를 모두 뺀다.
LunchSetup switchGroups(List<FoodGroup> groups, LunchSetup lunch, {required bool on}) {
  List<String> change(List<String> excluded, Set<String> targets) => [
    ...excluded.where((it) => !targets.contains(it)),
    if (!on) ...targets,
  ];
  return lunch.cafeteria
      ? (
          cafeteria: true,
          excludedCategoryIds: lunch.excludedCategoryIds,
          excludedNames: change(lunch.excludedNames, {
            for (final group in groups)
              for (final food in group.foods) food.name,
          }),
        )
      : (
          cafeteria: false,
          excludedCategoryIds: change(lunch.excludedCategoryIds, {for (final group in groups) group.key}),
          excludedNames: lunch.excludedNames,
        );
}

/// 음식 하나를 빼거나 되돌린다.
LunchSetup flipFood(LunchSetup lunch, String name) => (
  cafeteria: lunch.cafeteria,
  excludedCategoryIds: lunch.excludedCategoryIds,
  excludedNames: lunch.excludedNames.contains(name)
      ? [...lunch.excludedNames.where((it) => it != name)]
      : [...lunch.excludedNames, name],
);

// 혼자 하는 게임의 결과는 이 기기에서 정하고 서버에 보내지 않는다. 정하는 방법은 서버의 GameDealer와 같다
const _reelSize = 32;
const _reelIndex = 30;
const _ladderRows = 9;
final _random = Random.secure();

LunchResult dealLunch(List<Food> foods) {
  final order = [...foods]..shuffle(_random);
  final index = _random.nextInt(order.length);
  // 고르게 섞은 차례를 되풀이하되 멈출 자리에 고른 음식이 오게 한다. Dart의 %는 음수가 나오지 않는다
  final offset = (index - _reelIndex) % order.length;
  return LunchResult(
    order[index].name,
    order[index].detail,
    reel: [for (var i = 0; i < _reelSize; i++) order[(i + offset) % order.length]],
    index: _reelIndex,
  );
}

WheelResult dealWheel(List<WheelItem> items) {
  var left = _random.nextInt(items.fold(0, (sum, it) => sum + it.weight)), index = 0;
  while (left >= items[index].weight) {
    left -= items[index++].weight;
  }
  // 칸의 경계에 멈춰 어느 쪽인지 헷갈리지 않게 가운데 쪽에 멈춘다
  return WheelResult(items[index].name, '', items: items, index: index, at: .18 + _random.nextDouble() * .64);
}

/// 사다리의 모양만으로는 결과가 고르지 않아서, 아래에 놓이는 결과의 자리를 고르게 섞는다.
LadderResult dealLadder(List<String> names, List<String> outcomes) {
  final gaps = names.length - 1;
  List<Rung> rungs;
  do {
    rungs = [];
    for (var row = 0; row < _ladderRows; row++) {
      for (var column = 0; column < gaps; column++) {
        // 옆 칸과 이어지면 어디로 갈지 알 수 없다
        if (!rungs.contains((row: row, column: column - 1)) && _random.nextDouble() < (gaps == 1 ? .6 : .45)) {
          rungs.add((row: row, column: column));
        }
      }
    }
  } while (!Iterable<int>.generate(gaps).every((column) => rungs.any((it) => it.column == column)));
  final placed = [...outcomes]..shuffle(_random);
  final ends = [for (var i = 0; i < names.length; i++) ladderPath(rungs, i).last.column];
  final hits = [
    for (var i = 0; i < names.length; i++)
      if (placed[ends[i]] != pass) i,
  ];
  final first = hits.firstOrNull ?? 0;
  return LadderResult(
    names[first],
    placed[ends[first]] + (hits.length > 1 ? ' 외 ${hits.length - 1}명' : ''),
    names: names,
    rungs: rungs,
    outcomes: placed,
    ends: ends,
  );
}

/// 사다리를 타는 길의 꺾이는 곳. row는 위에서부터의 높이(0~10)다.
List<Rung> ladderPath(List<Rung> rungs, int start) {
  final path = [(row: 0, column: start)];
  var column = start;
  for (var row = 0; row < _ladderRows; row++) {
    final step = rungs.contains((row: row, column: column))
        ? 1
        : rungs.contains((row: row, column: column - 1))
        ? -1
        : 0;
    if (step == 0) continue;
    path
      ..add((row: row + 1, column: column))
      ..add((row: row + 1, column: column += step));
  }
  return path..add((row: _ladderRows + 1, column: column));
}

/// 결과가 사람보다 적으면 나머지는 "통과"다.
List<String> outcomesFor(int count, List<String> outcomes) => [
  for (var i = 0; i < count; i++) i < outcomes.length ? outcomes[i] : pass,
];

/// 결과 한 줄: "나래 · 커피 사기". 음식의 종류는 적지 않는다.
String resultLine(GameType game, String title, String detail) => game == GameType.ladder ? '$title · $detail' : title;
