import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/get_bytes.dart';

class ClassroomRemoteDataSource {
  const ClassroomRemoteDataSource(this._dio);

  static const _path = '/api/me/classrooms';

  // 서버가 학교에 다녀와서 답하므로 오래 걸린다
  static final _schoolOptions = Options(receiveTimeout: const Duration(seconds: 30));

  final Dio _dio;

  Future<void> connectSchool(String password) =>
      _dio.post<void>('$_path/connection', data: {'password': password}, options: _schoolOptions);

  Future<List<dynamic>> findFree(Map<String, dynamic> slot) async =>
      (await _dio.get<List<dynamic>>(_path, queryParameters: slot, options: _schoolOptions)).data!;

  Future<List<dynamic>> getReservations() async =>
      (await _dio.get<List<dynamic>>('$_path/reservations', options: _schoolOptions)).data!;

  Future<Uint8List> getPermit(String number) =>
      getBytes(_dio, '$_path/reservations/$number/permit', receiveTimeout: _schoolOptions.receiveTimeout);

  Future<Map<String, dynamic>> reserve(Map<String, dynamic> body) async =>
      (await _dio.post<Map<String, dynamic>>('$_path/reservations', data: body, options: _schoolOptions)).data!;
}
