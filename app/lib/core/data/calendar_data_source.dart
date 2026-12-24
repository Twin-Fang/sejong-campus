import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// 서버가 학교에서 받은 학사일정. 받지 못하면 앱에 담아 둔 파일(web/public/calendar.json)을 읽는다.
class CalendarDataSource {
  const CalendarDataSource(this._dio);

  final Dio _dio;

  Future<List<dynamic>> getRows() async {
    try {
      final rows = (await _dio.get<List<dynamic>>('/api/campus/schedules')).data!;
      // 서버가 학교에 연결하지 못하면 빈 목록을 준다
      if (rows.isNotEmpty) return rows;
    } on DioException catch (error) {
      debugPrint('학사일정을 받지 못해 담아 둔 파일을 읽음: ${error.type}');
    }
    final json = jsonDecode(await rootBundle.loadString('assets/calendar.json')) as Map<String, dynamic>;
    return json['rows'] as List<dynamic>;
  }
}
