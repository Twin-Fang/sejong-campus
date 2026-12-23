import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// 로컬 서버를 볼 때는 --dart-define=API_BASE_URL=http://localhost:8080
const _baseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'https://api.sejong-campus.chuseok22.com');
const _timeout = Duration(seconds: 10);

final dioProvider = Provider<Dio>((ref) {
  final dio = Dio(BaseOptions(baseUrl: _baseUrl, connectTimeout: _timeout, receiveTimeout: _timeout));
  if (kDebugMode) {
    // 화면에는 안내 문구만 보이므로 실제 원인은 개발 로그로 본다
    dio.interceptors.add(
      LogInterceptor(requestHeader: false, responseHeader: false, logPrint: (line) => debugPrint('$line')),
    );
  }
  ref.onDispose(dio.close);
  return dio;
});
