import 'package:dio/dio.dart';

import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/study_timer.dart';
import '../models/study_timer_models.dart';

/// 서버의 `/api/me/study/**`. 시간은 서버만 센다.
class StudyTimerRepository {
  const StudyTimerRepository(this._dio);

  static const _root = '/api/me/study';

  final Dio _dio;

  Future<Map<String, dynamic>> _call(String method, String path, [Map<String, dynamic>? query]) => guardRequest(
    () async => (await _dio.request<Map<String, dynamic>>(
      path,
      queryParameters: query,
      options: Options(method: method),
    )).data!,
  );

  Future<StudyStatus> getStatus() async => studyStatusFromJson(await _call('GET', _root));

  /// 이미 도는 중이면 도는 기록을 그대로 준다.
  Future<StudyStatus> start() async => studyStatusFromJson(await _call('POST', '$_root/sessions'));

  /// 한도를 지금부터 3시간 뒤로 미룬다. 이미 끝난 기록이면 STUDY_ENDED 오류다.
  Future<StudyStatus> keepGoing(String id) async =>
      studyStatusFromJson(await _call('POST', '$_root/sessions/$id/continue'));

  /// 이미 끝난 기록이면 끝난 그대로 준다.
  Future<StudySession> stop(String id) async => studySessionFromJson(await _call('POST', '$_root/sessions/$id/stop'));

  Future<StudyRecords> getMonth(int year, int month) async =>
      studyRecordsFromJson(await _call('GET', '$_root/records', {'month': '$year-${'$month'.padLeft(2, '0')}'}));

  Future<StudyRanking> getRanking(StudyPeriod period, StudyScope scope) async =>
      studyRankingFromJson(await _call('GET', '$_root/ranking', {'period': period.code, 'scope': scope.code}));

  Future<StudyGroupRanking> getGroupRanking(StudyPeriod period, StudyGroupBy by) async =>
      studyGroupRankingFromJson(await _call('GET', '$_root/ranking/groups', {'period': period.code, 'by': by.code}));

  Future<void> join() => guardRequest(() => _dio.put<void>('$_root/ranking'));

  Future<void> leave() => guardRequest(() => _dio.delete<void>('$_root/ranking'));
}
