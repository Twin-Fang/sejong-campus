import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';

import '../../../../core/network/dio_exception_mapper.dart';
import '../../domain/entities/campus_event.dart';
import '../../domain/entities/campus_geometry.dart';
import '../../domain/repositories/campus_repository.dart';
import '../datasources/campus_remote_data_source.dart';
import '../models/campus_event_model.dart';
import '../models/campus_geometry_model.dart';

class CampusRepositoryImpl implements CampusRepository {
  CampusRepositoryImpl(this._remote);

  final CampusRemoteDataSource _remote;

  late final Future<CampusGeometry> _geometry = rootBundle
      .loadString('assets/campus_map.json')
      .then((text) => campusGeometryFromJson(jsonDecode(text) as Map<String, dynamic>));

  @override
  Future<CampusGeometry> getGeometry() => _geometry;

  @override
  Future<CampusData> getCampus() async {
    final known = {for (final building in (await _geometry).buildings) building.name}..remove('');
    try {
      final [rows, counts] = await Future.wait([_remote.getEvents(), _remote.getBuildings()]);
      final events = [for (final row in rows) ?campusEventFromJson(row as Map<String, dynamic>, known)];
      // 진행 중과 다가오는 행사를 서울의 지금 시각으로 가른다. 날짜만 있는 시작일은 그날 0시부터 진행 중이다
      final seoul = DateTime.now().toUtc().add(const Duration(hours: 9)).toIso8601String().substring(0, 16);
      return CampusData(
        now: [
          for (final event in events)
            if (event.start.compareTo(seoul) <= 0) event,
        ],
        upcoming: [
          for (final event in events)
            if (event.start.compareTo(seoul) > 0) event,
        ],
        noticeCounts: {for (final row in counts) row['name'] as String: row['noticeCount'] as int},
      );
    } on DioException catch (error) {
      throw toAppException(error);
    }
  }

  @override
  Future<List<BuildingNotice>> getNotices(String building) async {
    try {
      final rows = await _remote.getNotices(building);
      return [for (final row in rows) buildingNoticeFromJson(row as Map<String, dynamic>)];
    } on DioException catch (error) {
      throw toAppException(error);
    }
  }
}
