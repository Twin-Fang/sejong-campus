import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/get_bytes.dart';

const _clubs = '/api/clubs', _mine = '/api/me/clubs';

class ClubRemoteDataSource {
  const ClubRemoteDataSource(this._dio);

  final Dio _dio;

  Future<List<dynamic>> getClubs() async => (await _dio.get<List<dynamic>>(_clubs)).data!;

  Future<Map<String, dynamic>> getClub(String id) => _get('$_clubs/${Uri.encodeComponent(id)}');

  Future<Map<String, dynamic>> getMine() => _get(_mine);

  Future<Map<String, dynamic>> getManaged(String id) => _get(_managed(id));

  Future<void> putSaved(String id) => _dio.put<void>('$_mine/saved/${Uri.encodeComponent(id)}');

  Future<void> deleteSaved(String id) => _dio.delete<void>('$_mine/saved/${Uri.encodeComponent(id)}');

  Future<void> postApplication(Map<String, dynamic> body) => _dio.post<void>('$_mine/applications', data: body);

  Future<void> putIntroduction(String id, Map<String, dynamic> body) => _dio.put<void>(_managed(id), data: body);

  Future<void> createPost(String id, Map<String, dynamic> body) => _dio.post<void>('${_managed(id)}/posts', data: body);

  Future<void> updatePost(String id, String postId, Map<String, dynamic> body) =>
      _dio.put<void>('${_managed(id)}/posts/${Uri.encodeComponent(postId)}', data: body);

  Future<void> deletePost(String id, String postId) =>
      _dio.delete<void>('${_managed(id)}/posts/${Uri.encodeComponent(postId)}');

  Future<void> postTransfer(String id, String code) =>
      _dio.post<void>('${_managed(id)}/transfer', data: {'code': code});

  Future<Map<String, dynamic>> getMembers(String id) => _get('${_managed(id)}/members');

  Future<Map<String, dynamic>> postMembers(String id, List<String> studentIds) async =>
      (await _dio.post<Map<String, dynamic>>('${_managed(id)}/members', data: {'studentIds': studentIds})).data!;

  /// [personId]가 me면 스스로 빠진다.
  Future<void> deleteMember(String id, String personId) => _dio.delete<void>('${_managed(id)}/members/$personId');

  Future<List<dynamic>> getChatRooms(String id) async => (await _dio.get<List<dynamic>>(_chatRooms(id))).data!;

  Future<void> postChatRoom(String id, String name) => _dio.post<void>(_chatRooms(id), data: {'name': name});

  Future<void> putChatRoom(String id, String roomId, String name) =>
      _dio.put<void>('${_chatRooms(id)}/$roomId', data: {'name': name});

  Future<void> deleteChatRoom(String id, String roomId) => _dio.delete<void>('${_chatRooms(id)}/$roomId');

  Future<Map<String, dynamic>> enterChatRoom(String id, String roomId) async =>
      (await _dio.post<Map<String, dynamic>>('${_chatRooms(id)}/$roomId/chat')).data!;

  Future<Map<String, dynamic>> uploadImage(String purpose, String fileName, Uint8List bytes) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/files',
      data: FormData.fromMap({'purpose': purpose, 'file': MultipartFile.fromBytes(bytes, filename: fileName)}),
    );
    return response.data!;
  }

  // 공지, 행사, 투표, 명부, 지원서는 모두 한 동아리 아래의 주소라 [path]만 다르다

  Future<Map<String, dynamic>> getAt(String id, String path, [Map<String, dynamic>? query]) async =>
      (await _dio.get<Map<String, dynamic>>('${_managed(id)}/$path', queryParameters: query)).data!;

  /// 돌려줄 것이 없는 주소면 null이다.
  Future<Map<String, dynamic>?> sendAt(String method, String id, String path, [Object? body]) async {
    final data = (await _dio.request<Object?>(
      '${_managed(id)}/$path',
      data: body,
      options: Options(method: method),
    )).data;
    return data is Map<String, dynamic> ? data : null;
  }

  Future<Uint8List> download(String id, String path) => getBytes(_dio, '${_managed(id)}/$path');

  /// 내가 올린 비공개 파일.
  Future<Uint8List> downloadMine(String fileId) => getBytes(_dio, '/api/files/$fileId/content');

  Future<List<dynamic>> getPastForms(String id) async =>
      (await _dio.get<List<dynamic>>('${_managed(id)}/events/forms')).data!;

  Future<List<dynamic>> getHomes() async => (await _dio.get<List<dynamic>>('$_mine/home')).data!;

  Future<List<dynamic>> getRecruits() async => (await _dio.get<List<dynamic>>('$_mine/recruits')).data!;

  Future<Map<String, dynamic>> getInvitation(String code) async =>
      (await _dio.get<Map<String, dynamic>>('$_mine/invitation', queryParameters: {'code': code})).data!;

  Future<Map<String, dynamic>> postInvitation(String code) async =>
      (await _dio.post<Map<String, dynamic>>('$_mine/invitation', data: {'code': code})).data!;

  String _managed(String id) => '$_mine/${Uri.encodeComponent(id)}';

  String _chatRooms(String id) => '${_managed(id)}/chat-rooms';

  Future<Map<String, dynamic>> _get(String path) async => (await _dio.get<Map<String, dynamic>>(path)).data!;
}
