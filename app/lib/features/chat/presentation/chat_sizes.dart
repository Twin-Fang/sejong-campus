import 'package:flutter/widgets.dart';

/// 채팅 화면의 치수. #1139의 기준표 3장을 따르고, 다시 재면 여기만 고친다.
abstract final class ChatSize {
  // 얼굴의 모서리와 안쪽 여백(크기에 대한 비율). 채팅에서만 더 둥글고, 캐릭터가 잘리지 않게 여백을 늘린다
  static const faceRadius = .4;
  static const faceInset = .12;

  // 목록
  static const kindHeight = 38.0;
  static const kindGap = 6.0;
  static const kindPadding = 14.0;
  static const kindFont = 14.0;
  static const listSide = 16.0;
  static const rowHeight = 72.0;
  static const rowPadding = 8.0;
  static const listFace = 48.0;
  static const listFaceGap = 12.0;
  static const listName = 16.0;
  static const listCount = 15.0;
  static const listTag = 12.0;
  static const listTagWidth = 88.0;
  static const listPreview = 14.0;
  static const listPreviewLine = 18 / 14;
  static const listTime = 12.0;
  static const listMute = 14.0;
  static const badge = 20.0;
  static const badgeFont = 12.0;
  static const swipeAction = 72.0;

  // 머리줄
  static const barHeight = 56.0;
  static const barTitle = 17.0;
  static const barCount = 16.0;
  static const barAbout = 12.0;

  // 대화 위에 뜬 카드: 공지와 새 메시지 미리 보기
  static const cardSide = 10.0;
  static const cardHeight = 44.0;
  static const cardRadius = 8.0;
  static const cardFont = 14.0;
  static const cardName = 130.0;

  // 대화
  static const side = 10.0;
  static const face = 36.0;
  static const faceGap = 6.0;
  static const name = 12.0;
  static const joinedGap = 6.0;
  static const startGap = 12.0;
  static const bubblePadding = EdgeInsets.fromLTRB(10, 7, 10, 8);
  static const bubbleRadius = 15.0;
  static const bubbleFont = 16.0;
  static const bubbleLine = 20 / 16;
  static const tail = 3.0;

  /// 말풍선이 차지하는 가장 넓은 폭(화면 폭에 대한 비율).
  static const theirMost = .62;
  static const myMost = .69;
  static const quoteFont = 12.0;
  static const quoteLine = 16 / 12;
  static const meta = 11.0;
  static const metaGap = 5.0;
  static const pillPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 6);
  static const pillRadius = 14.0;
  static const pillFont = 12.0;
  static const photo = 240.0;
  static const photoGap = 3.0;
  static const document = 230.0;
  static const toEnd = 40.0;

  // 입력 칸
  static const button = 44.0;
  static const write = 4.0;
  static const writeRadius = 22.0;
  static const send = 36.0;

  /// 자판을 아직 띄우지 않았을 때 + 판과 이모티콘 판의 높이. 아래 안전 영역을 포함한다.
  static const keyboard = 336.0;
  static const addCircle = 50.0;
  static const addRow = 92.0;
  static const addFont = 12.0;

  // 길게 누른 메뉴와 서랍
  static const menuWidth = 220.0;

  /// 메뉴와 누른 줄의 사이, 남의 말에서 띄울 때의 왼쪽. 말풍선의 왼쪽과 같다.
  static const menuGap = 4.0;
  static const menuLeft = side + face + faceGap;
  static const menuRow = 44.0;
  static const menuFont = 15.0;
  static const menuRadius = 12.0;
  static const drawer = .82;
  static const drawerFace = 40.0;
  static const drawerRow = 52.0;
}
