import '../entities/campus_event.dart';
import '../entities/campus_facility.dart';
import '../entities/campus_geometry.dart';

abstract interface class CampusRepository {
  Future<CampusGeometry> getGeometry();

  Future<CampusData> getCampus();

  Future<List<BuildingNotice>> getNotices(String building);

  /// 서버가 학교에서 받지 못했으면 비어 있다.
  Future<List<CampusFacility>> getFacilities();
}
