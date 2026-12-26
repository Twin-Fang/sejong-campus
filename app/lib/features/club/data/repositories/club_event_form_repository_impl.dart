import 'dart:typed_data';

import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/club_event_form.dart';
import '../../domain/repositories/club_event_form_repository.dart';
import '../datasources/club_remote_data_source.dart';
import '../models/club_event_form_model.dart';

class ClubEventFormRepositoryImpl implements ClubEventFormRepository {
  const ClubEventFormRepositoryImpl(this._remote);

  final ClubRemoteDataSource _remote;

  @override
  Future<void> send(
    String clubId,
    String eventId,
    Map<String, List<String>> answers, {
    required String? receiptId,
    required bool edits,
  }) => _send(edits ? 'PUT' : 'POST', clubId, '$eventId/application', {
    'answers': answersJson(answers),
    'receiptId': receiptId,
  });

  @override
  Future<void> cancel(String clubId, String eventId) => _send('DELETE', clubId, '$eventId/application');

  @override
  Future<void> changeReceipt(String clubId, String eventId, String receiptId) =>
      _send('PUT', clubId, '$eventId/application/receipt', {'receiptId': receiptId});

  @override
  Future<String> uploadReceipt(String fileName, Uint8List bytes) => _upload('CLUB_EVENT_RECEIPT', fileName, bytes);

  @override
  Future<String> uploadPhoto(String fileName, Uint8List bytes) => _upload('CLUB_EVENT_PHOTO', fileName, bytes);

  @override
  Future<Uint8List> getPhoto(EventPhotoKey key) => guardRequest(
    () => switch (key.applicant) {
      null => _remote.downloadMine(key.fileId),
      (:final clubId, :final eventId, :final id) => _remote.download(
        clubId,
        'events/$eventId/applications/$id/files/${key.fileId}',
      ),
    },
  );

  @override
  Future<List<PastEventForm>> getPastForms(String clubId) => guardRequest(
    () async => [
      for (final row in await _remote.getPastForms(clubId)) pastEventFormFromJson(row as Map<String, dynamic>),
    ],
  );

  @override
  Future<ClubEventApplicants> getApplicants(String clubId, String eventId) => guardRequest(
    () async => clubEventApplicantsFromJson(await _remote.getAt(clubId, 'events/$eventId/applications')),
  );

  @override
  Future<Uint8List> download(String clubId, String eventId) =>
      guardRequest(() => _remote.download(clubId, 'events/$eventId/applications/download'));

  @override
  Future<void> markPaid(String clubId, String eventId, String id) =>
      _changePayment(clubId, eventId, id, ClubPaymentStatus.paid);

  @override
  Future<void> undoPaid(String clubId, String eventId, String id) =>
      _changePayment(clubId, eventId, id, ClubPaymentStatus.waiting);

  @override
  Future<void> askReceiptAgain(String clubId, String eventId, String id, String reason) =>
      _changePayment(clubId, eventId, id, ClubPaymentStatus.again, reason);

  @override
  Future<void> cancelApplicant(String clubId, String eventId, String id) =>
      _send('DELETE', clubId, '$eventId/applications/$id');

  @override
  Future<int> remindFee(String clubId, String eventId) async =>
      (await _send('POST', clubId, '$eventId/applications/remind'))!['reminded'] as int;

  Future<void> _changePayment(String clubId, String eventId, String id, ClubPaymentStatus status, [String? reason]) =>
      _send('PUT', clubId, '$eventId/applications/$id/payment', {'status': status.code, 'reason': reason});

  Future<String> _upload(String purpose, String fileName, Uint8List bytes) =>
      guardRequest(() async => (await _remote.uploadImage(purpose, fileName, bytes))['id'] as String);

  Future<Map<String, dynamic>?> _send(String method, String clubId, String path, [Map<String, dynamic>? body]) =>
      guardRequest(() => _remote.sendAt(method, clubId, 'events/$path', body));
}
