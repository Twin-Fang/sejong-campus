import '../../../core/links/open_link.dart';
import '../domain/entities/game.dart';

const gamesPath = '/games';

String roomPath(String id) => '$gamesPath/rooms/$id';

String soloPath(GameType game) => '$gamesPath/${game.name}';

/// 방 만들기의 주소. [chatRoomId]가 있으면 그 채팅방에서 열어 만들자마자 보낸다.
String createPath({GameType? game, String? chatRoomId}) =>
    '${Uri(path: '$gamesPath/new', queryParameters: {'game': ?game?.name, 'chat': ?chatRoomId})}';

/// 다른 앱으로 부를 때 보내는 글.
String inviteText(GameRoom room) => "'${room.name}'에서 같이 정해요.\n${webUrl(roomPath(room.id))}";

/// "초밥을", "만두를".
String withObject(String word) => '$word${_hasFinal(word) ? '을' : '를'}';

/// "룰렛은", "사다리 타기는".
String withTopic(String word) => '$word${_hasFinal(word) ? '은' : '는'}';

/// 끝 글자에 받침이 있는지.
bool _hasFinal(String word) {
  final last = word.runes.last;
  return last >= 0xAC00 && last <= 0xD7A3 && (last - 0xAC00) % 28 > 0;
}

// 웹(web/components/Icon.tsx)과 같은 선이다
const listPath = 'M5 7h14M5 12h14M5 17h14';
const linkPath =
    'M10 14a4 4 0 0 0 5.7 0l3-3A4 4 0 0 0 13 5.3l-1.2 1.2M14 10a4 4 0 0 0-5.7 0l-3 3A4 4 0 0 0 11 18.7l1.2-1.2';
const savePath = 'M12 4v10M8 10l4 4 4-4M5 19h14';
const mealPath = 'M7 4v16M4 4v4a3 3 0 0 0 6 0V4M17 20v-6M17 14V4c-2 1-3 3.2-3 6v4Z';
const peoplePath =
    'M9 5a3 3 0 1 0 0 6a3 3 0 1 0 0-6M3.5 19a5.5 5.5 0 0 1 11 0M15.5 5.4a3 3 0 0 1 0 5.2M17 14.2a5.5 5.5 0 0 1 3.5 4.8';
const talkPath =
    'M5 5h14a1 1 0 0 1 1 1v10a1 1 0 0 1-1 1h-8l-5 3v-3H5a1 1 0 0 1-1-1V6a1 1 0 0 1 1-1ZM8.5 11v.1M12 11v.1M15.5 11v.1';
const eyePath =
    'M3 12c2.2-4 5.2-6 9-6s6.8 2 9 6c-2.2 4-5.2 6-9 6s-6.8-2-9-6ZM12 9.6a2.4 2.4 0 1 0 0 4.8a2.4 2.4 0 1 0 0-4.8';
const alertPath = 'M12 4.5 20.5 19h-17ZM12 10.5v3.5M12 16.6v.1';
const plusPath = 'M12 5v14M5 12h14';
const minusPath = 'M5 12h14';
const removePath = 'M7 7l10 10M17 7L7 17';
const soundOnPath = 'M5 9.5v5h3.5l4.5 4v-13l-4.5 4ZM16.5 9a4 4 0 0 1 0 6M18.8 6.5a7.5 7.5 0 0 1 0 11';
const soundOffPath = 'M5 9.5v5h3.5l4.5 4v-13l-4.5 4ZM16.5 10l4 4M20.5 10l-4 4';
const morePath = 'M6 12v.1M12 12v.1M18 12v.1';
