import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/get_bytes.dart';

class AuthRemoteDataSource {
  const AuthRemoteDataSource(this._dio);

  // 로그인은 서버가 학교 포털에 다녀오므로 다른 요청보다 오래 걸린다
  static const _portalTimeout = Duration(seconds: 30);

  final Dio _dio;

  Future<Map<String, dynamic>> login(String studentId, String password) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/auth/login',
      data: {'studentId': studentId, 'password': password},
      options: Options(receiveTimeout: _portalTimeout),
    );
    return response.data!;
  }

  Future<void> signup(Map<String, Object?> body) => _dio.post<void>('/api/auth/signup', data: body);

  Future<Map<String, dynamic>> checkInviteCode(String code) async =>
      (await _dio.post<Map<String, dynamic>>('/api/auth/invite-code', data: {'code': code})).data!;

  /// [deviceToken]을 주면 서버가 그 기기를 알림 받을 기기에서 지운다.
  Future<void> logout(String? deviceToken) =>
      _dio.post<void>('/api/auth/logout', data: deviceToken == null ? null : {'deviceToken': deviceToken});

  Future<Map<String, dynamic>> getMe() async => (await _dio.get<Map<String, dynamic>>('/api/me')).data!;

  Future<Map<String, dynamic>> patchProfile(Map<String, Object?> body) async =>
      (await _dio.patch<Map<String, dynamic>>('/api/me/profile', data: body)).data!;

  Future<Map<String, dynamic>> putAvatar(String code) async =>
      (await _dio.put<Map<String, dynamic>>('/api/me/avatar', data: {'avatar': code})).data!;

  Future<String> uploadPhoto(Uint8List jpg) async =>
      (await _dio.post<Map<String, dynamic>>(
            '/api/files',
            data: FormData.fromMap({
              'purpose': 'PROFILE_PHOTO',
              'file': MultipartFile.fromBytes(jpg, filename: 'profile.jpg'),
            }),
          )).data!['id']
          as String;

  Future<Map<String, dynamic>> putPhoto(String photoId) async =>
      (await _dio.put<Map<String, dynamic>>('/api/me/photo', data: {'photoId': photoId})).data!;

  Future<Map<String, dynamic>> deletePhoto() async => (await _dio.delete<Map<String, dynamic>>('/api/me/photo')).data!;

  Future<Uint8List> getPhoto(String path) => getBytes(_dio, path);

  Future<Map<String, dynamic>> putIntroduction(Map<String, Object?> body) async =>
      (await _dio.put<Map<String, dynamic>>('/api/me/introduction', data: body)).data!;

  Future<Map<String, dynamic>> putHomeLayout(Map<String, Object?> body) async =>
      (await _dio.put<Map<String, dynamic>>('/api/me/home-layout', data: body)).data!;

  Future<Map<String, dynamic>> putSearchable(bool searchable) async =>
      (await _dio.put<Map<String, dynamic>>('/api/me/searchable', data: {'searchable': searchable})).data!;

  Future<Map<String, dynamic>> getPublicProfile(String memberId) async =>
      (await _dio.get<Map<String, dynamic>>('/api/members/${Uri.encodeComponent(memberId)}/profile')).data!;

  Future<void> reportProfile(String memberId, String reason) =>
      _dio.put<void>('/api/members/${Uri.encodeComponent(memberId)}/report', data: {'reason': reason});

  Future<void> deleteMe() => _dio.delete<void>('/api/me');
}
