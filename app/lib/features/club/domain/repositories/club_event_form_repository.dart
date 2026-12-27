import 'dart:typed_data';

import '../entities/club_event_form.dart';

/// 행사의 참석 신청서와 참가비의 약속. 실패하면 AppException을 던진다.
abstract interface class ClubEventFormRepository {
  /// 신청서를 내거나, [edits]면 고친다. 송금 캡처를 아직 올리지 않았으면 [receiptId]가 null이다.
  Future<void> send(
    String clubId,
    String eventId,
    Map<String, List<String>> answers, {
    required String? receiptId,
    required bool edits,
  });

  Future<void> cancel(String clubId, String eventId);

  /// 송금 캡처만 올리거나 바꾼다. 답하는 기한이 지나도 된다.
  Future<void> changeReceipt(String clubId, String eventId, String receiptId);

  /// 올린 파일의 id를 돌려준다.
  Future<String> uploadReceipt(String fileName, Uint8List bytes);

  Future<String> uploadPhoto(String fileName, Uint8List bytes);

  Future<Uint8List> getPhoto(EventPhotoKey key);

  Future<List<PastEventForm>> getPastForms(String clubId);

  Future<ClubEventApplicants> getApplicants(String clubId, String eventId);

  Future<Uint8List> download(String clubId, String eventId);

  Future<void> markPaid(String clubId, String eventId, String id);

  /// 냈다고 표시한 것을 되돌린다.
  Future<void> undoPaid(String clubId, String eventId, String id);

  Future<void> askReceiptAgain(String clubId, String eventId, String id, String reason);

  Future<void> cancelApplicant(String clubId, String eventId, String id);

  /// 참가비를 내지 않은 사람에게 하루 한 번 다시 알린다. 알린 사람 수를 돌려준다.
  Future<int> remindFee(String clubId, String eventId);
}
