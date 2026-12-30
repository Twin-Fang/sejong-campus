import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// 로그인해야 받는 파일의 내용.
Future<Uint8List> getBytes(Dio dio, String path, {Duration? receiveTimeout}) async {
  try {
    final options = Options(responseType: ResponseType.bytes, receiveTimeout: receiveTimeout);
    return (await dio.get<Uint8List>(path, options: options)).data!;
  } on DioException catch (error) {
    // 바이트로 받으면 오류 안내({reason, message})도 바이트로 온다. 풀어야 서버의 문구가 보인다
    final response = error.response;
    final body = response?.data;
    if (response == null || body is! List<int>) rethrow;
    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(body));
    } on FormatException {
      throw error; // 앞단이 낸 오류는 JSON이 아니다
    }
    throw error.copyWith(
      response: Response<dynamic>(
        requestOptions: response.requestOptions,
        statusCode: response.statusCode,
        data: decoded,
      ),
    );
  }
}
