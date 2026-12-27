import '../domain/entities/friend.dart';

const peoplePath =
    'M9 5a3 3 0 1 0 0 6a3 3 0 1 0 0-6M3.500 19v-1a4 4 0 0 1 4-4h3a4 4 0 0 1 4 4v1M15.500 5.300a3 3 0 0 1 0 5.400M17 14.200a4 4 0 0 1 3.500 3.800v1';
const searchPath = 'M11 4.500a6.500 6.500 0 1 0 0 13a6.500 6.500 0 1 0 0-13M16 16l4 4';
const qrPath = 'M5 5h5v5H5ZM14 5h5v5h-5ZM5 14h5v5H5ZM14 14h2v2h-2ZM18 18h1v1M14 19h1M19 14v1';
const scanPath =
    'M4.500 9V5.500a1 1 0 0 1 1-1H9M15 4.500h3.500a1 1 0 0 1 1 1V9M19.500 15v3.500a1 1 0 0 1-1 1H15M9 19.500H5.500a1 1 0 0 1-1-1V15M8 12h8';

/// 찾은 학생에게 할 일. 누를 수 없는 상태도 같은 자리에 적는다.
String relationLabel(FriendRelation relation) => switch (relation) {
  FriendRelation.none => '친구 신청하기',
  FriendRelation.requested => '신청했어요',
  FriendRelation.received => '받기',
  FriendRelation.friend => '친구예요',
};
