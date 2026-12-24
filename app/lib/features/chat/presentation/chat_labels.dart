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

/// 목록의 마지막 말.
String previewText(ChatMessage message) => message.content.isEmpty ? '사진을 보냈어요' : message.content;

/// "23학번 소리디자인학과 이**"를 "이** 님"과 "23학번 소리디자인학과"로 나눈다.
({String name, String? about}) splitName(String peer) {
  final at = peer.lastIndexOf(' ');
  return at < 0 ? (name: peer, about: null) : (name: '${peer.substring(at + 1)} 님', about: peer.substring(0, at));
}
