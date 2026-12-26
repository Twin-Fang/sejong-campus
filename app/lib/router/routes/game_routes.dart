import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/session_store.dart';
import '../../features/game/domain/entities/game.dart';
import '../../features/game/presentation/pages/game_create_page.dart';
import '../../features/game/presentation/pages/game_room_page.dart';
import '../../features/game/presentation/pages/games_page.dart';
import '../../features/game/presentation/pages/solo_game_page.dart';
import '../../features/intro/presentation/widgets/guest_view.dart';
import '../member_page.dart';

/// 미니게임의 주소. 웹과 같고, /games/rooms/:id는 초대 링크와 QR, 채팅 카드의 주소다. 방 만들기만 로그인해야 한다.
List<RouteBase> gameRoutes(SessionStore session) => [
  GoRoute(path: '/games', builder: (_, _) => const GamesPage()),
  GoRoute(
    path: '/games/new',
    builder: (_, state) {
      final query = state.uri.queryParameters;
      return memberPage(
        session,
        GuestTab.games,
        GameCreatePage(game: GameType.of(query['game']) ?? GameType.lunch, chatRoomId: query['chat']),
      );
    },
  ),
  GoRoute(
    path: '/games/rooms/:id',
    builder: (_, state) => GameRoomPage(key: state.pageKey, id: state.pathParameters['id']!),
  ),
  for (final game in GameType.values)
    GoRoute(
      path: '/games/${game.name}',
      builder: (_, _) => SoloGamePage(key: ValueKey(game), game: game),
    ),
];
