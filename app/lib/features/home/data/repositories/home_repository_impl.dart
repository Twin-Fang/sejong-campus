import 'package:flutter/foundation.dart';

import '../../../../core/data/calendar_asset_data_source.dart';
import '../../../notice/data/models/notice_model.dart';
import '../../../notice/data/repositories/guard_request.dart';
import '../../../notice/domain/entities/notice_category.dart';
import '../../domain/entities/home_data.dart';
import '../../domain/repositories/home_repository.dart';
import '../datasources/home_remote_data_source.dart';
import '../models/home_models.dart';

class HomeRepositoryImpl implements HomeRepository {
  const HomeRepositoryImpl(this._remote, this._schedule);

  final HomeRemoteDataSource _remote;
  final CalendarAssetDataSource _schedule;

  @override
  Future<List<ClosingNotice>> getClosingToday() => _rows(_remote.getClosingToday, closingFromJson);

  @override
  Future<List<CampusEvent>> getCampusEvents() => _rows(_remote.getCampusEvents, eventFromJson);

  @override
  Future<OpenPage> getOpenPage({required int page, NoticeCategory? category, String? department}) =>
      guardRequest(() async {
        final json = await _remote.getOpenPage(page, category?.name.toUpperCase(), department);
        return OpenPage([
          for (final row in json['content'] as List<dynamic>) noticeFromJson(row as Map<String, dynamic>),
        ], (json['page'] as Map<String, dynamic>)['totalElements'] as int);
      });

  @override
  Future<Map<NoticeCategory, int>> getOpenCategories(String? department) => guardRequest(
    () async => {
      for (final row in await _remote.getOpenCategories(department))
        categoryFromCode(row['category'] as String): row['count'] as int,
    },
  );

  @override
  Future<List<UpcomingNotice>> getUpcoming() => _rows(_remote.getUpcoming, upcomingFromJson);

  @override
  Future<List<Recommendation>> getRecommendations() => _rows(_remote.getRecommendations, recommendationFromJson);

  @override
  Future<List<ContestPick>> getPicks(PickKind kind) => _rows(
    () => _remote.getPicks(switch (kind) {
      PickKind.contest => 'contests',
      PickKind.activity => 'activities',
    }),
    pickFromJson,
  );

  @override
  Future<Activity> getActivity() => guardRequest(() async => activityFromJson(await _remote.getActivity()));

  @override
  Future<void> addInterest(NoticeCategory category) =>
      guardRequest(() => _remote.addInterest(category.name.toUpperCase()));

  @override
  Future<List<ScheduleRow>> getSchedule() async {
    try {
      return [
        for (final row in await _schedule.getRows())
          ScheduleRow(
            title: row['title'] as String,
            from: DateTime.parse(row['from'] as String),
            to: DateTime.parse(row['to'] as String),
          ),
      ];
    } catch (error) {
      // 파일이 잘못돼도 홈의 다른 구역은 보인다. 학사일정 구역만 빠진다
      debugPrint('학사일정을 읽지 못함: ${error.runtimeType}');
      return const [];
    }
  }

  Future<List<T>> _rows<T>(Future<List<dynamic>> Function() request, T Function(Map<String, dynamic>) parse) =>
      guardRequest(() async => [for (final row in await request()) parse(row as Map<String, dynamic>)]);
}
