import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/get_bytes.dart';
import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/quiz.dart';
import '../models/quiz_models.dart';

/// 서버의 `/api/quizzes/**`.
class QuizRepository {
  const QuizRepository(this._dio);

  static const _root = '/api/quizzes';

  final Dio _dio;

  // 번호는 주소에서 올 수 있다
  static String _quiz(String id) => '$_root/${Uri.encodeComponent(id)}';
  static String _room(String id) => '$_root/rooms/${Uri.encodeComponent(id)}';

  Future<Map<String, dynamic>> _call(String method, String path, [Object? body]) => guardRequest(
    () async => (await _dio.request<Map<String, dynamic>>(
      path,
      data: body,
      options: Options(method: method),
    )).data!,
  );

  /// 답이 없는 요청.
  Future<void> _send(String method, String path, [Object? body]) => guardRequest(
    () => _dio.request<void>(
      path,
      data: body,
      options: Options(method: method),
    ),
  );

  Future<List<Map<String, dynamic>>> _list(String path) =>
      guardRequest(() async => (await _dio.get<List<dynamic>>(path)).data!.cast<Map<String, dynamic>>());

  Future<List<QuizSummary>> getQuizzes() async => [for (final row in await _list(_root)) quizSummaryFromJson(row)];

  Future<Quiz> getQuiz(String id) async => quizFromJson(await _call('GET', _quiz(id)));

  Future<Quiz> create(QuizDraft draft) async => quizFromJson(await _call('POST', _root, quizToJson(draft)));

  /// [updatedAt]은 마지막으로 받은 값이다. 그 뒤에 다른 곳에서 고쳤으면 저장하지 않고 QUIZ_CHANGED가 온다.
  Future<Quiz> save(String id, QuizDraft draft, String updatedAt) async =>
      quizFromJson(await _call('PUT', _quiz(id), {...quizToJson(draft), 'updatedAt': updatedAt}));

  Future<void> complete(String id) => _send('POST', '${_quiz(id)}/complete');

  Future<void> delete(String id) => _send('DELETE', _quiz(id));

  /// 문제의 사진을 올린다. 문제에 붙이는 것은 저장할 때 한다.
  Future<String> uploadPhoto(String fileName, Uint8List bytes) async =>
      (await _call(
            'POST',
            '/api/files',
            FormData.fromMap({'purpose': 'QUIZ_IMAGE', 'file': MultipartFile.fromBytes(bytes, filename: fileName)}),
          ))['id']
          as String;

  Future<Uint8List> getPhoto(String path) => guardRequest(() => getBytes(_dio, path));

  /// 연 방의 id를 준다.
  Future<String> open(String quizId, QuizRoomSettings settings) async =>
      (await _call('POST', '$_root/rooms', {
            'quizId': quizId,
            'settings': {
              'name': settings.name,
              'nicknameAllowed': settings.isNicknameAllowed,
              'hostPlays': settings.hostPlays,
              'nickname': settings.nickname,
            },
          }))['id']
          as String;

  Future<List<HostingRoom>> getHosting() async => [
    for (final row in await _list('$_root/rooms/hosting')) hostingRoomFromJson(row),
  ];

  /// 네 글자 코드로 방의 id를 찾는다.
  Future<String> findByCode(String code) async =>
      (await _call('GET', '$_root/room-codes/${Uri.encodeComponent(code)}'))['id'] as String;

  /// [isMember]가 거짓이면 로그인하지 않고 구경하는 방이다.
  Future<QuizRoom> getRoom(String id, {required bool isMember}) async =>
      quizRoomFromJson(await _call('GET', '${_room(id)}${isMember ? '' : '/watch'}'));

  /// 방이 바뀌었는지만 가볍게 묻는다. [watcherId]는 구경하는 화면만 보낸다.
  Future<QuizPulse> getPulse(String id, {String? watcherId}) async =>
      quizPulseFromJson(await _call('GET', '${_room(id)}/pulse${watcherId == null ? '' : '?watcherId=$watcherId'}'));

  /// 방장이 보고 있다고 알리며 묻는다. 10초 동안 부르지 않으면 서버가 끊긴 것으로 본다.
  Future<QuizPulse> sendHostPulse(String id) async => quizPulseFromJson(await _call('POST', '${_room(id)}/host-pulse'));

  /// 실명 방이면 [nickname]이 null이다.
  Future<QuizRoom> join(String id, String? nickname) async =>
      quizRoomFromJson(await _call('PUT', '${_room(id)}/participation', {'nickname': nickname}));

  /// 방에서 나간다. 방장이면 잠깐 나가기다.
  Future<void> leave(String id) => _send('DELETE', '${_room(id)}/participation');

  /// 다음 문제로 넘긴다. [number]는 지금 보이는 문제이고, 대기실이면 0을 보내 시작한다. 여러 번 눌러도 한 번만 넘어간다.
  Future<QuizRoom> next(String id, int number) async =>
      quizRoomFromJson(await _call('POST', '${_room(id)}/next', {'number': number}));

  /// 지금 문제를 마감한다.
  Future<QuizRoom> stop(String id, int number) async =>
      quizRoomFromJson(await _call('POST', '${_room(id)}/stop', {'number': number}));

  Future<QuizRoom> end(String id) async => quizRoomFromJson(await _call('POST', '${_room(id)}/end'));

  Future<QuizRoom> again(String id) async => quizRoomFromJson(await _call('POST', '${_room(id)}/again'));

  Future<void> answer(String id, int number, String answer) =>
      _send('POST', '${_room(id)}/answers', {'number': number, 'answer': answer});

  /// 채팅방에 방이나([isResult]가 거짓) 마지막 순위를 남긴다. 다시 보낼 때는 [messageId]가 같아야 두 번 남지 않는다.
  Future<void> share(String id, {required String chatRoomId, required String messageId, required bool isResult}) =>
      _send('POST', '${_room(id)}/shares', {
        'chatRoomId': chatRoomId,
        'clientMessageId': messageId,
        'result': isResult,
      });

  /// [aboutQuiz]면 문제를, 아니면 방과 이름을 신고한다. [reason]은 커뮤니티 신고와 같은 까닭의 값이다.
  Future<void> report(String id, String reason, {required bool aboutQuiz}) =>
      _send('POST', '${_room(id)}/reports', {'aboutQuiz': aboutQuiz, 'reason': reason, 'detail': ''});

  Future<List<QuizPast>> getResults() async => [for (final row in await _list('$_root/results')) quizPastFromJson(row)];

  Future<QuizResult> getResult(String roomId, String round) async => quizResultFromJson(
    await _call('GET', '$_root/results/${Uri.encodeComponent(roomId)}/${Uri.encodeComponent(round)}'),
  );
}
