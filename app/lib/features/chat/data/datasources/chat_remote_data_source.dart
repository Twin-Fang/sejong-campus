import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/get_bytes.dart';

const _rooms = '/api/chat/rooms';

class ChatRemoteDataSource {
  const ChatRemoteDataSource(this._dio);

  final Dio _dio;

  /// [path]는 /api/chat/rooms 뒤의 주소다.
  Future<Map<String, dynamic>> get(String path, [Map<String, Object?>? query]) async =>
      (await _dio.get<Map<String, dynamic>>('$_rooms$path', queryParameters: query)).data!;

  Future<List<dynamic>> getList(String path) async => (await _dio.get<List<dynamic>>('$_rooms$path')).data!;

  Future<Map<String, dynamic>> post(String path, Map<String, Object?> body) async =>
      (await _dio.post<Map<String, dynamic>>('$_rooms$path', data: body)).data!;

  Future<void> put(String path, [Map<String, Object?>? body]) => _dio.put<void>('$_rooms$path', data: body);

  Future<void> delete(String path) => _dio.delete<void>('$_rooms$path');

  Future<Uint8List> getFile(String path) => getBytes(_dio, '$_rooms$path');

  Future<Map<String, dynamic>> upload(String purpose, String name, Uint8List bytes) async =>
      (await _dio.post<Map<String, dynamic>>(
        '/api/files',
        data: FormData.fromMap({'purpose': purpose, 'file': MultipartFile.fromBytes(bytes, filename: name)}),
      )).data!;
}
