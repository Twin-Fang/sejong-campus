import 'package:flutter/widgets.dart';

/// 채팅 화면의 치수. #1139의 기준표에서 iPhone 카카오톡을 잰 값(8장, 10장)을 따른다.
abstract final class ChatSize {
  // 얼굴의 모서리와 안쪽 여백(크기에 대한 비율). 채팅에서만 더 둥글고, 캐릭터가 잘리지 않게 여백을 늘린다
  static const faceRadius = .4;
  static const faceInset = .12;

  // 목록
  static const kindHeight = 38.0;
  static const kindGap = 6.0;
  static const kindPadding = 16.0;
  static const kindFont = 14.0;
  static const listSide = 16.0;
  static const rowHeight = 66.0;
  static const rowPadding = 9.0;
  static const listFace = 48.0;
  static const listFaceGap = 12.0;
  static const listName = 16.0;
  static const listCount = 16.0;
  static const listTag = 12.0;
  static const listTagWidth = 88.0;
  static const listPreview = 14.0;
  static const listPreviewLine = 19 / 14;

  /// 갈래 칩 안의 안 읽은 방 수.
  static const kindBadge = 16.0;
  static const listTime = 12.0;
  static const listMute = 14.0;
  static const badge = 18.0;
  static const badgeFont = 11.0;
  static const swipeAction = 72.0;

  // 머리줄
  static const barHeight = 46.0;
  static const barTitle = 15.0;
  static const barCount = 15.0;
  static const barAbout = 12.0;

  // 대화 위에 뜬 카드: 공지와 새 메시지 미리 보기
  static const cardSide = 10.0;
  static const cardHeight = 44.0;
  static const cardRadius = 8.0;
  static const cardFont = 14.0;
  static const cardName = 130.0;

  // 대화
  static const side = 10.0;
  static const face = 34.0;
  static const faceGap = 8.0;
  static const name = 12.0;
  static const nameLine = 15 / 12;
  static const nameGap = 3.0;
  static const joinedGap = 6.0;
  static const startGap = 12.0;
  static const bubblePadding = EdgeInsets.symmetric(horizontal: 10, vertical: 8);
  static const bubbleRadius = 15.0;
  static const bubbleFont = 15.0;
  static const bubbleLine = 18 / 15;
  static const tail = 2.0;

  /// 말풍선이 차지하는 가장 넓은 폭(화면 폭에 대한 비율).
  static const bubbleMost = .69;
  static const bubbleLeast = 35.0;
  static const quoteFont = 12.0;
  static const quoteLine = 16 / 12;
  static const meta = 10.0;
  static const metaGap = 5.0;
  static const pillPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 5);
  static const pillRadius = 13.0;
  static const pillFont = 11.0;
  static const photo = 272.0;
  static const photoGap = 3.0;
  static const document = 230.0;
  static const toEnd = 39.0;
  static const toEndSide = 20.0;
  static const toEndBottom = 3.0;

  // 공감. 달린 공감의 모양은 재지 못한 값이다
  static const reactionPick = 24.0;
  static const reactionPicked = 36.0;
  static const reactionIcon = 16.0;
  static const reactionFont = 12.0;
  static const reactionGap = 4.0;
  static const reactionLeast = Size(44, 26);

  // 입력 칸
  static const button = 44.0;
  static const writeSide = 20.0;

  /// 답장을 적거나 이모티콘 판을 열었을 때의 좌우.
  static const writeSideWide = 10.0;
  static const writeHeight = 47.0;
  static const writeTop = 6.0;

  /// 입력 칸 아래의 빈자리. 자판이 없으면 아래 안전 영역에 조금 걸친다.
  static const writeBottom = 11.0;
  static const writeIntoSafe = 5.0;
  static const writeRadius = 23.5;
  static const send = 32.0;

  // 입력 칸과 한 판이 되는 답장. 글은 판의 왼쪽에서 17이다
  static const replyHead = 53.0;
  static const replyLeft = 17.0;
  static const replyClose = 24.0;

  /// 자판을 아직 띄우지 않았을 때 이모티콘 판의 높이. 아래 안전 영역을 포함한다.
  static const keyboard = 291.0;

  // 더하기를 누르면 올라오는 판
  static const addRadius = 35.0;
  static const addHandle = Size(37, 6);
  static const addRow = 46.0;
  static const addIcon = 20.0;
  static const addLeft = 23.0;
  static const addGap = 16.0;
  static const addFont = 15.0;

  // 밀어서 답장
  static const replyMost = 75.0;
  static const replyCircle = 30.0;
  static const replySide = 32.0;

  // 길게 누른 메뉴
  static const menuWidth = 260.0;

  /// 메뉴와 누른 줄의 사이, 남의 말에서 띄울 때의 왼쪽과 내 말에서 띄울 때의 오른쪽.
  static const menuGap = 4.0;
  static const menuLeft = 62.0;
  static const menuRight = 20.0;
  static const menuRow = 44.0;

  /// 메뉴와 공감 줄의 사이.
  static const menuPanelGap = 5.0;
  static const menuFont = 15.0;
  static const menuRadius = 12.0;

  // 방 정보
  static const infoSide = 14.0;
  static const infoGap = 13.0;
  static const infoRadius = 12.0;
  static const infoTop = 27.0;
  static const infoMainFace = 80.0;
  static const infoTitle = 20.0;
  static const infoHead = 13.0;
  static const infoFace = 39.0;
  static const infoRow = 50.0;
  static const infoFont = 15.0;
}
