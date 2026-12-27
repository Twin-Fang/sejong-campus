import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/datasources/game_remote_data_source.dart';
import 'data/repositories/game_repository_impl.dart';
import 'domain/entities/game.dart';
import 'domain/game_rules.dart';
import 'domain/repositories/game_repository.dart';

final gameRepositoryProvider = Provider<GameRepository>(
  (ref) => GameRepositoryImpl(GameRemoteDataSource(ref.watch(dioProvider))),
);

/// 잠시 쉬는 게임. 받지 못해도 혼자 하는 게임은 할 수 있어 화면은 켜진 것으로 본다.
final restingGamesProvider = FutureProvider.autoDispose<Set<GameType>>(
  (ref) => ref.watch(gameRepositoryProvider).getResting(),
);

/// 점심 메뉴 추천이 고르는 음식. 참이면 오늘의 교내 식당이다. 바뀐 목록이 보이게 화면을 다시 볼 때와 돌릴 때 새로 받는다.
final gameFoodsProvider = FutureProvider.autoDispose.family<List<FoodGroup>, bool>(
  (ref, cafeteria) => ref.watch(gameRepositoryProvider).getFoods(cafeteria: cafeteria),
);

/// 혼자 할 때 고르고 적은 것. 사다리의 사람도 적는다.
typedef SoloSetup = ({LunchSetup lunch, List<String> names, List<String> outcomes, List<WheelItem> items});

const emptyLunch = (cafeteria: false, excludedCategoryIds: <String>[], excludedNames: <String>[]);

final soloSetupProvider = NotifierProvider<SoloSetupNotifier, SoloSetup>(SoloSetupNotifier.new);

/// 이 화면을 떠났다 돌아와도, 방을 만들 때도 적은 것을 이어 쓴다. 앱을 다시 켜면 처음 값이고 서버에 보내지 않는다.
class SoloSetupNotifier extends Notifier<SoloSetup> {
  @override
  SoloSetup build() => (
    lunch: emptyLunch,
    names: const ['1번', '2번', '3번', '4번'],
    outcomes: const ['커피 사기', pass, pass, pass],
    items: [
      for (final name in const ['떡볶이', '마라탕', '초밥', '돈가스', '국밥']) (name: name, weight: 1),
    ],
  );

  void change({LunchSetup? lunch, List<String>? names, List<String>? outcomes, List<WheelItem>? items}) => state = (
    lunch: lunch ?? state.lunch,
    names: names ?? state.names,
    outcomes: outcomes ?? state.outcomes,
    items: items ?? state.items,
  );
}
