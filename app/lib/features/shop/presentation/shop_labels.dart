import 'package:flutter/widgets.dart';

import '../../../core/errors/app_exception.dart';
import '../../notice/presentation/notice_labels.dart';
import '../domain/entities/shop.dart';

// 웹(web/lib/shop.ts)과 같은 글이다.

const nearbyPath = '/nearby';
const shopRequestsPath = '$nearbyPath/requests';

const beerPath =
    'M6 8h9v11.5H6ZM15 10.5h2.5a1.5 1.5 0 0 1 1.5 1.5v3a1.5 1.5 0 0 1-1.5 1.5H15M6 8a2.5 2.5 0 0 1 1-4.5 3.5 3.5 0 0 1 6 0A2.5 2.5 0 0 1 15 8M9 11.5V16M12 11.5V16';
const pinPath =
    'M12 20.5s-6.5-5.6-6.5-10.5a6.5 6.5 0 0 1 13 0c0 4.9-6.5 10.5-6.5 10.5ZM12 8a2 2 0 1 0 0 4a2 2 0 1 0 0-4';
const ticketPath =
    'M5 6.5h14a1 1 0 0 1 1 1v2.3a2.3 2.3 0 0 0 0 4.4v2.3a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1v-2.3a2.3 2.3 0 0 0 0-4.4V7.5a1 1 0 0 1 1-1ZM14 10v4';
const bookmarkPath = 'M7.5 4h9A1.5 1.5 0 0 1 18 5.5V20l-6-4-6 4V5.5A1.5 1.5 0 0 1 7.5 4Z';
const searchPath = 'M10.5 4a6.5 6.5 0 1 0 0 13a6.5 6.5 0 1 0 0-13M15.5 15.5 20 20';
const nextPath = 'm9 6 6 6-6 6';
const checkPath = 'M5 12.5l4.5 4.5L19 7.5';

extension ShopKindLook on ShopKind {
  String get label => switch (this) {
    ShopKind.meal => '밥집',
    ShopKind.cafe => '카페',
    ShopKind.bar => '술집',
    ShopKind.etc => '그 밖',
  };

  String get icon => switch (this) {
    ShopKind.meal => 'M7 4v16M4 4v4a3 3 0 0 0 6 0V4M17 20v-6M17 14V4c-2 1-3 3.2-3 6v4Z',
    ShopKind.cafe => 'M5 8h11v6a5 5 0 0 1-5 5h-1a5 5 0 0 1-5-5ZM16 9.5h1.5a2.5 2.5 0 0 1 0 5H16M8 5V3.5M12 5V3.5',
    ShopKind.bar => beerPath,
    ShopKind.etc => 'M6 8.5h12l1 11.5H5ZM9 11V7.5a3 3 0 0 1 6 0V11',
  };

  /// 사진이 없는 자리의 바탕과 그림의 색.
  (Color, Color) get tone => switch (this) {
    ShopKind.meal => (const Color(0xFFFDEFB9), const Color(0xFF8A5A00)),
    ShopKind.cafe => (const Color(0xFFE2EDFC), const Color(0xFF135FCD)),
    _ => etcTone,
  };
}

const etcTone = (Color(0xFFEFEAFE), Color(0xFF6D50CB));

extension ShopMoodLabel on ShopMood {
  String get label => switch (this) {
    ShopMood.alone => '혼밥',
    ShopMood.group => '과모임',
    ShopMood.lateNight => '늦은 밤',
    ShopMood.study => '공부하기',
  };
}

extension ShopReportReasonLabel on ShopReportReason {
  String get label => switch (this) {
    ShopReportReason.wrongInfo => '다른 가게가 나오거나 종류가 달라요',
    ShopReportReason.closed => '문을 닫은 가게예요',
    ShopReportReason.dealChanged => '제휴 내용이 달라요',
    ShopReportReason.other => '다른 이유가 있어요',
  };
}

extension ShopLabel on Shop {
  /// "화양리 · 밥집".
  String get aboutText => [?area, kind.label].join(' · ');

  String get path => '$nearbyPath/$id';

  /// 길 찾기는 카카오맵으로 넘긴다. 이름과 좌표를 주소에 남기지 않는다.
  String get wayUrl => 'https://map.kakao.com/link/to/$placeId';
}

/// "2027년 1월 3일까지".
String endsText(DateTime endsOn) => '${pastDateLabel(endsOn)}까지';

/// "5시간 남았어요", "25분 남았어요".
String timeLeftText(DateTime expiresAt) {
  final minutes = (expiresAt.difference(DateTime.now()).inSeconds / 60).ceil();
  if (minutes <= 0) return '끝났어요';
  return minutes < 60 ? '$minutes분 남았어요' : '${minutes ~/ 60}시간 남았어요';
}

/// 없거나 숨긴 가게, 또는 틀린 주소.
bool isShopGone(Object? error) => error is AppException && const {400, 404}.contains(error.statusCode);
