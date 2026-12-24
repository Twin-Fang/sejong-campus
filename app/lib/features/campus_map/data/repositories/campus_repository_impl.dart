import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';

import '../../../../core/network/dio_exception_mapper.dart';
import '../../domain/entities/campus_event.dart';
import '../../domain/entities/campus_facility.dart';
import '../../domain/entities/campus_geometry.dart';
import '../../domain/repositories/campus_repository.dart';
import '../datasources/campus_remote_data_source.dart';
import '../models/campus_event_model.dart';
import '../models/campus_facility_model.dart';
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
      return CampusData(
        events: [for (final row in rows) ?campusEventFromJson(row as Map<String, dynamic>, known)],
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

  @override
  Future<List<CampusFacility>> getFacilities() async {
    try {
      return [for (final row in await _remote.getFacilities()) campusFacilityFromJson(row as Map<String, dynamic>)];
    } on DioException catch (error) {
      throw toAppException(error);
    }
  }
}
