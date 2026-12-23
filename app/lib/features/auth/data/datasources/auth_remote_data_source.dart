import 'package:dio/dio.dart';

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

  Future<void> logout() => _dio.post<void>('/api/auth/logout');

  Future<Map<String, dynamic>> getMe() async => (await _dio.get<Map<String, dynamic>>('/api/me')).data!;

  Future<Map<String, dynamic>> patchProfile(Map<String, Object?> body) async =>
      (await _dio.patch<Map<String, dynamic>>('/api/me/profile', data: body)).data!;

  Future<void> deleteMe() => _dio.delete<void>('/api/me');
}
