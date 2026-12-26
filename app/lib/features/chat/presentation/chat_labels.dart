import '../../notice/presentation/notice_labels.dart';
import '../domain/entities/chat.dart';

const _weekdays = ['월', '화', '수', '목', '금', '토', '일'];

/// 목록의 때: "09:30", "어제", "12월 23일".
String roomTimeText(DateTime at) => switch (daysLeft(seoulTime(at))) {
  0 => clockText(at),
  -1 => '어제',
  _ => monthDay(seoulTime(at)),
};

/// 날이 바뀌는 자리: "12월 25일 금요일".
String chatDayText(DateTime at) {
  final seoul = seoulTime(at);
  return '${monthDay(seoul)} ${_weekdays[seoul.weekday - 1]}요일';
}

/// 메시지 하나를 한 줄로 줄인 것.
String previewText(ChatMessage message) => message.content.isEmpty ? '사진을 보냈어요' : message.content;

// 서버가 탈퇴한 학생에게 붙이는 이름. 학번과 학과가 없어 줄이면 "학생"만 남는다
const _withdrawn = '탈퇴한 학생';

/// "24학번 컴퓨터공학과 한세종"을 이름만으로 줄인다.
String shortName(String name) => name == _withdrawn ? name : name.substring(name.lastIndexOf(' ') + 1);

/// "23학번 소리디자인학과 이**"를 "이** 님"과 "23학번 소리디자인학과"로 나눈다.
({String name, String? about}) splitName(String peer) {
  final at = peer.lastIndexOf(' ');
  return at < 0 || peer == _withdrawn
      ? (name: peer, about: null)
      : (name: '${peer.substring(at + 1)} 님', about: peer.substring(0, at));
}

/// 목록과 머리줄의 방 이름. 친구 방은 서로 이름을 알아 학번과 학과를 뺀다.
String roomName(ChatRoom room) => switch (room.peer) {
  null => room.title,
  final peer when room.domain == ChatDomain.friend => shortName(peer),
  final peer => peer,
};

/// 답장 위에 적는 이름. 1:1 방에서는 머리줄처럼 이름만, 이름을 가리는 단체 방에서는 말풍선 위와 같게 적는다.
String replyName(ChatRoom room, ChatReply reply) {
  final sender = reply.sender ?? '';
  if (reply.senderId == room.myParticipantId) return '나';
  final hidesName = const {ChatDomain.market, ChatDomain.club, ChatDomain.gather, null}.contains(room.domain);
  return room.isGroup && hidesName ? sender : shortName(sender);
}

/// 목록의 마지막 말. 이름을 밝히는 과목과 팀 방에서는 누가 한 말인지도 적는다.
String roomPreview(ChatRoom room, ChatMessage last) =>
    !last.isNote && room.isGroup && const {ChatDomain.course, ChatDomain.team}.contains(room.domain)
    ? '${shortName(last.sender)}: ${previewText(last)}'
    : previewText(last);

/// 한 서비스의 목록에서 방 아래에 적는 글.
String roomLabel(ChatRoom room) => room.isOfficial
    ? '동아리 회장단'
    : room.isGroup
    ? room.label ?? '단체 채팅'
    : [?room.label, room.title].join(' · ');

/// 여러 서비스가 섞인 목록에서 방 아래에 적는 글.
String mixedLabel(ChatRoom room) => switch (room.domain) {
  ChatDomain.friend => '친구',
  ChatDomain.team => '팀 채팅',
  ChatDomain.course => ['과목 채팅', ?room.label].join(' · '),
  ChatDomain.market => ['장터', ?room.label, if (!room.isGroup) room.title].join(' · '),
  ChatDomain.gather => ['같이 하기', ?room.label].join(' · '),
  ChatDomain.club when room.isOfficial => roomLabel(room),
  ChatDomain.club => ['동아리', ?room.label].join(' · '),
  null => roomLabel(room),
};
