import 'dart:typed_data';

import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/event.dart';
import '../../domain/repositories/event_repository.dart';
import '../datasources/event_remote_data_source.dart';
import '../models/event_models.dart';

class EventRepositoryImpl implements EventRepository {
  const EventRepositoryImpl(this._remote);

  final EventRemoteDataSource _remote;

  @override
  Future<Events> getEvents() => guardRequest(() async => eventsFromJson(await _remote.get('')));

  @override
  Future<Paged<EventSummary>> getPast(int page) => _events('/past', page);

  @override
  Future<CampusEvent> getEvent(String id) => guardRequest(() async => eventFromJson(await _remote.get(_event(id))));

  @override
  Future<EntryResult> apply(String id) =>
      guardRequest(() async => entryResultFromJson(await _remote.post('${_event(id)}/entries')));

  @override
  Future<void> cancelEntry(String id) => guardRequest(() => _remote.send('DELETE', '${_event(id)}/entries/me'));

  @override
  Future<EventTicket> getTicket(String id) =>
      guardRequest(() async => ticketFromJson(await _remote.get('${_event(id)}/ticket')));

  @override
  Future<void> setAlarm(String id, bool on) =>
      guardRequest(() => _remote.send(on ? 'PUT' : 'DELETE', '${_event(id)}/alarm'));

  @override
  Future<EventOptions> getOptions() => guardRequest(() async => optionsFromJson(await _remote.get('/options')));

  @override
  Future<Paged<EventSummary>> getHosted(int page) => _events('/hosted', page);

  @override
  Future<String> create(EventInput input) =>
      guardRequest(() async => (await _remote.post('', eventToJson(input)))['id'] as String);

  @override
  Future<void> update(String id, EventInput input) =>
      guardRequest(() => _remote.send('PUT', _event(id), eventToJson(input)));

  @override
  Future<void> cancel(String id) => guardRequest(() => _remote.send('POST', '${_event(id)}/cancel'));

  @override
  Future<EventStatus> getStatus(String id) =>
      guardRequest(() async => statusFromJson(await _remote.get('${_event(id)}/status')));

  @override
  Future<Paged<EventPerson>> getPeople(String id, String query, int page) => guardRequest(
    () async => pagedFromJson(await _remote.get('${_event(id)}/entries', {'q': query, 'page': page}), personFromJson),
  );

  @override
  Future<Uint8List> downloadPeople(String id) => guardRequest(() => _remote.download('${_event(id)}/entries/download'));

  @override
  Future<int> pass(String id) =>
      guardRequest(() async => (await _remote.post('${_event(id)}/pass'))['promoted'] as int);

  @override
  Future<EventCheckIn> checkInByCode(String id, String code) => _checkIn(id, {'code': code});

  @override
  Future<EventCheckIn> checkInByEntry(String id, String entryId) => _checkIn(id, {'entryId': entryId});

  Future<EventCheckIn> _checkIn(String id, Map<String, Object?> body) =>
      guardRequest(() async => checkInFromJson(await _remote.post('${_event(id)}/check-ins', body)));

  Future<Paged<EventSummary>> _events(String path, int page) =>
      guardRequest(() async => pagedFromJson(await _remote.get(path, {'page': page}), eventSummaryFromJson));

  // 행사의 id는 알림의 주소에서 올 수 있다
  String _event(String id) => '/${Uri.encodeComponent(id)}';
}
