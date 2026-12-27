import 'dart:typed_data';

import '../entities/event.dart';

/// 행사 신청과 현장 확인. 실패하면 AppException을 던진다.
abstract interface class EventRepository {
  Future<Events> getEvents();

  Future<Paged<EventSummary>> getPast(int page);

  /// 신청하기 전 한 시간 안에 한 번은 불러야 한다. 이때 서버가 신청할 수 있는 학생인지 확인해 둔다.
  Future<CampusEvent> getEvent(String id);

  /// 같은 학생이 여러 번 보내도 같은 순번을 받는다.
  Future<EntryResult> apply(String id);

  Future<void> cancelEntry(String id);

  Future<EventTicket> getTicket(String id);

  /// 여는 시각 10분 전에 받는 알림을 켜고 끈다.
  Future<void> setAlarm(String id, bool on);

  Future<EventOptions> getOptions();

  /// 내가 맡은 곳에서 올린 행사.
  Future<Paged<EventSummary>> getHosted(int page);

  /// 올린 행사의 id를 준다.
  Future<String> create(EventInput input);

  Future<void> update(String id, EventInput input);

  Future<void> cancel(String id);

  Future<EventStatus> getStatus(String id);

  Future<Paged<EventPerson>> getPeople(String id, String query, int page);

  /// 신청한 사람의 명단(CSV).
  Future<Uint8List> downloadPeople(String id);

  /// 늦었거나 빈 자리를 다음 순번에게 넘기고, 새로 당첨된 사람 수를 준다.
  Future<int> pass(String id);

  /// 찍은 QR의 글로 확인한다.
  Future<EventCheckIn> checkInByCode(String id, String code);

  /// 명단에서 고른 사람을 확인한다.
  Future<EventCheckIn> checkInByEntry(String id, String entryId);
}
