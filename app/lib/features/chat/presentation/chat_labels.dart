import '../../notice/presentation/notice_labels.dart';
import '../domain/entities/chat.dart';

const _weekdays = ['월', '화', '수', '목', '금', '토', '일'];

/// 채팅의 시각: "오전 9:30".
String chatClockText(DateTime at) {
  final DateTime(:hour, :minute) = seoulTime(at);
  return '${hour < 12 ? '오전' : '오후'} ${hour % 12 == 0 ? 12 : hour % 12}:${'$minute'.padLeft(2, '0')}';
}

/// 목록의 때: "오전 9:30", "어제", "12월 23일".
String roomTimeText(DateTime at) => switch (daysLeft(seoulTime(at))) {
  0 => chatClockText(at),
  -1 => '어제',
  _ => monthDay(seoulTime(at)),
};

/// 날이 바뀌는 자리: "2026년 12월 25일 금요일".
String chatDayText(DateTime at) {
  final seoul = seoulTime(at);
  return '${pastDateLabel(seoul)} ${_weekdays[seoul.weekday - 1]}요일';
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

/// 이름을 모두 밝히는 방. 나머지는 이름을 가려서 학번과 학과까지 보여야 누구인지 구별된다.
bool _isNamed(ChatRoom room) => const {ChatDomain.friend, ChatDomain.course, ChatDomain.team}.contains(room.domain);

/// 말풍선 위에 적는 이름.
String senderName(ChatRoom room, String sender) => _isNamed(room) ? shortName(sender) : sender;

/// 답장 위에 적는 이름. 1:1 방에서는 이름만 적는다.
String replyName(ChatRoom room, ChatReply reply) {
  if (reply.senderId == room.myParticipantId) return '나';
  final sender = reply.sender ?? '';
  return room.isGroup ? senderName(room, sender) : shortName(sender);
}

final _aboutPerson = RegExp(r'^\d{2}학번 .*(?<= )(?=\S+ 님이 )');

/// 들어오고 나간 것과 공지를 고정한 안내. 이름을 밝히는 방에서는 "24학번 컴퓨터공학과 한세종 님이"를 이름만으로 줄인다.
String noteText(ChatRoom room, ChatMessage note) =>
    _isNamed(room) ? note.content.replaceFirst(_aboutPerson, '') : note.content;

/// 목록의 마지막 말. 이름을 밝히는 과목과 팀 방에서는 누가 한 말인지도 적는다.
String roomPreview(ChatRoom room, ChatMessage last) => last.isNote
    ? noteText(room, last)
    : last.senderId != room.myParticipantId &&
          room.isGroup &&
          const {ChatDomain.course, ChatDomain.team}.contains(room.domain)
    ? '${shortName(last.sender)}: ${previewText(last)}'
    : previewText(last);

/// 목록에서 이름 옆에 옅게 적는 한 마디. 동아리 방은 이름이 비슷해서 늘 동아리 이름을 적고, 나머지는 여러 서비스가 섞인 목록([isMixed])에서만 적는다.
String? roomTag(ChatRoom room, {required bool isMixed}) => switch (room.domain) {
  ChatDomain.club when room.isOfficial => '회장단',
  ChatDomain.club => room.label ?? '동아리',
  _ when !isMixed => null,
  ChatDomain.friend => '친구',
  ChatDomain.team => '팀',
  ChatDomain.course => '과목',
  ChatDomain.market => '장터',
  ChatDomain.gather => '같이 하기',
  ChatDomain.support => '공식',
  null => room.label,
};
