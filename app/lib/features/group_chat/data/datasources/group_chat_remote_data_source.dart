import 'package:dio/dio.dart';

class GroupChatRemoteDataSource {
  const GroupChatRemoteDataSource(this._dio);

  final Dio _dio;

  Future<List<dynamic>> getCourseChats() async => (await _dio.get<List<dynamic>>('/api/course-chats')).data!;

  Future<Map<String, dynamic>> enterCourseChat(Map<String, Object?> body) async =>
      (await _dio.post<Map<String, dynamic>>('/api/course-chats', data: body)).data!;

  /// [path]는 /api/team-chats 뒤의 주소다.
  Future<Map<String, dynamic>> getTeam(String path, [Map<String, Object?>? query]) async =>
      (await _dio.get<Map<String, dynamic>>('/api/team-chats$path', queryParameters: query)).data!;

  Future<Map<String, dynamic>> postTeam(String path, [Map<String, Object?>? body]) async =>
      (await _dio.post<Map<String, dynamic>>('/api/team-chats$path', data: body)).data!;

  Future<void> invite(String roomId, List<String> memberIds) =>
      _dio.post<void>('/api/team-chats/$roomId/members', data: {'memberIds': memberIds});
}
