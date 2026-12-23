import 'dart:convert';

import 'package:flutter/services.dart';

/// 웹의 수집기가 만든 학사일정(web/public/calendar.json)을 앱에 담아 둔 것.
// ponytail: 일정이 새로 모이면 파일을 다시 복사해야 한다. 서버가 내려 주게 되면 그 주소를 부른다
class CalendarAssetDataSource {
  const CalendarAssetDataSource();

  Future<List<dynamic>> getRows() async {
    final json = jsonDecode(await rootBundle.loadString('assets/calendar.json')) as Map<String, dynamic>;
    return json['rows'] as List<dynamic>;
  }
}
