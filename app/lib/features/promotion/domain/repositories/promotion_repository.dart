import 'dart:typed_data';

import '../entities/promotion.dart';

/// 세종캠퍼스가 여는 이벤트. 실패하면 AppException을 던진다. 크레딧 이벤트의 참여와 받기는 MeRepository에 있다.
abstract interface class PromotionRepository {
  Future<Promotions> getPromotions();

  /// 선착순은 누르기 전 한 시간 안에 한 번은 불러야 한다. 이때 서버가 조건을 채웠는지 확인해 둔다.
  Future<Promotion> getPromotion(String id);

  /// 추첨에 응모한다.
  Future<void> apply(String id);

  Future<void> cancelEntry(String id);

  /// 선착순으로 받는다. 받았으면 true, 모두 나갔으면 false다. 여러 번 보내도 결과가 같다.
  Future<bool> press(String id);

  /// 여는 시각 10분 전에 받는 알림을 켜고 끈다.
  Future<void> setAlarm(String id, bool on);

  /// 추첨에서 뽑힌 학생이 기프티콘을 받는다.
  Future<void> claimGifticon(String id);

  Future<Gifticon> getGifticon(String id);

  Future<Uint8List> getGifticonImage(String id);

  Future<void> setGifticonUsed(String id, bool used);

  Future<void> saveReceiver(String id, PrizeReceiver receiver);
}
