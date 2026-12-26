import '../../domain/entities/game.dart';

/// 서버의 GameFoodsResponse. 종류마다 묶는다.
List<FoodGroup> foodGroupsFromJson(Map<String, dynamic> json) {
  final foods = _rows(json['foods']);
  return [
    for (final category in _rows(json['categories']))
      (
        key: category['id'] as String,
        name: category['name'] as String,
        foods: [
          for (final food in foods)
            if (food['categoryId'] == category['id'])
              (
                name: food['name'] as String,
                detail: category['name'] as String,
                art: food['art'] as String?,
                imageUrl: food['imageUrl'] as String?,
                tone: category['tone'] as int,
              ),
        ],
      ),
  ];
}

/// 오늘의 교내 식당 메뉴를 식당마다 묶는다.
List<FoodGroup> cafeteriaGroupsFromJson(List<Map<String, dynamic>> json) {
  final menus = [for (final row in json) _foodFromJson(row)];
  return [
    for (final name in {for (final menu in menus) menu.detail})
      (key: name, name: name, foods: [...menus.where((it) => it.detail == name)]),
  ];
}

Food _foodFromJson(Map<String, dynamic> json) => (
  name: json['name'] as String,
  detail: json['detail'] as String? ?? '',
  art: json['art'] as String?,
  imageUrl: json['imageUrl'] as String?,
  tone: json['tone'] as int,
);

/// 서버의 GameRoomResponse.
GameRoom gameRoomFromJson(Map<String, dynamic> json) => GameRoom(
  id: json['id'] as String,
  code: json['code'] as String?,
  name: json['name'] as String? ?? '',
  game: GameType.of(json['game'])!,
  version: json['version'] as int,
  isClosed: json['closed'] as bool,
  closeReason: json['closeReason'] as String?,
  isJoined: json['joined'] as bool,
  isHost: json['host'] as bool,
  watcherCount: json['watcherCount'] as int,
  players: [
    for (final row in _rows(json['participants']))
      (id: row['id'] as String, name: row['name'] as String, isHost: row['host'] as bool, isMe: row['mine'] as bool),
  ],
  setup: switch (json['setup']) {
    final Map<String, dynamic> setup => _setupFromJson(setup),
    _ => null,
  },
  spinCount: json['spinCount'] as int,
  spin: switch (json['spin']) {
    final Map<String, dynamic> spin => (
      number: spin['number'] as int,
      game: GameType.of(spin['game'])!,
      startsAt: DateTime.parse(spin['startsAt'] as String),
      endsAt: DateTime.parse(spin['endsAt'] as String),
      result: switch (spin['result']) {
        final Map<String, dynamic> result => _resultFromJson(result),
        _ => null,
      },
    ),
    _ => null,
  },
  history: [
    for (final row in _rows(json['history']))
      (
        number: row['number'] as int,
        game: GameType.of(row['game'])!,
        title: row['title'] as String,
        detail: row['detail'] as String? ?? '',
      ),
  ],
  now: DateTime.parse(json['now'] as String),
);

GameSetup _setupFromJson(Map<String, dynamic> json) {
  final lunch = json['lunch'] as Map<String, dynamic>, wheel = json['wheel'] as Map<String, dynamic>;
  return (
    lunch: (
      cafeteria: lunch['cafeteria'] as bool,
      excludedCategoryIds: _texts(lunch['excludedCategoryIds']),
      excludedNames: _texts(lunch['excludedNames']),
    ),
    outcomes: _texts((json['ladder'] as Map<String, dynamic>)['outcomes']),
    people: wheel['people'] as bool,
    items: _itemsFromJson(wheel['items']),
  );
}

Map<String, Object?> setupToJson(GameSetup setup) => {
  'lunch': {
    'cafeteria': setup.lunch.cafeteria,
    'excludedCategoryIds': setup.lunch.excludedCategoryIds,
    'excludedNames': setup.lunch.excludedNames,
  },
  'ladder': {'outcomes': setup.outcomes},
  'wheel': {
    'people': setup.people,
    'items': [
      for (final item in setup.items) {'name': item.name, 'weight': item.weight},
    ],
  },
};

/// 서버의 GameResult. 그 게임의 것만 있다.
GameResult _resultFromJson(Map<String, dynamic> json) {
  final title = json['title'] as String, detail = json['detail'] as String? ?? '';
  return switch (json) {
    {'lunch': final Map<String, dynamic> lunch} => LunchResult(
      title,
      detail,
      reel: [for (final food in _rows(lunch['reel'])) _foodFromJson(food)],
      index: lunch['index'] as int,
    ),
    {'ladder': final Map<String, dynamic> ladder} => LadderResult(
      title,
      detail,
      names: _texts(ladder['names']),
      rungs: [for (final rung in ladder['rungs'] as List) (row: (rung as List)[0] as int, column: rung[1] as int)],
      outcomes: _texts(ladder['outcomes']),
      ends: (ladder['ends'] as List).cast<int>(),
    ),
    _ => WheelResult(
      title,
      detail,
      items: _itemsFromJson((json['wheel'] as Map<String, dynamic>)['items']),
      index: (json['wheel'] as Map<String, dynamic>)['index'] as int,
      at: ((json['wheel'] as Map<String, dynamic>)['at'] as num).toDouble(),
    ),
  };
}

/// 서버의 GamePulseResponse.
GamePulse pulseFromJson(Map<String, dynamic> json) =>
    (version: json['version'] as int, isClosed: json['closed'] as bool, watcherCount: json['watcherCount'] as int);

/// 채팅 메시지에 담긴 미니게임(ChatGameResponse). 이 버전의 앱이 모르는 게임이면 null이고 글로 보인다.
SharedGame? sharedGameFromJson(Object? json) => switch (json) {
  final Map<String, dynamic> it when GameType.of(it['game']) != null => (
    roomId: it['roomId'] as String,
    game: GameType.of(it['game'])!,
    name: it['name'] as String,
    number: it['number'] as int?,
    title: it['title'] as String? ?? '',
    detail: it['detail'] as String? ?? '',
  ),
  _ => null,
};

List<WheelItem> _itemsFromJson(Object? json) => [
  for (final row in _rows(json)) (name: row['name'] as String, weight: row['weight'] as int),
];

List<Map<String, dynamic>> _rows(Object? json) => (json! as List).cast<Map<String, dynamic>>();

List<String> _texts(Object? json) => (json! as List).cast<String>();
