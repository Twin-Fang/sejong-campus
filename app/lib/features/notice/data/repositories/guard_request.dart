import 'package:dio/dio.dart';

import '../../../../core/network/dio_exception_mapper.dart';

/// 통신 오류를 화면에 보여 줄 수 있는 AppException으로 바꾼다.
Future<T> guardRequest<T>(Future<T> Function() request) async {
  try {
    return await request();
  } on DioException catch (error, stackTrace) {
    Error.throwWithStackTrace(toAppException(error), stackTrace);
  }
}
