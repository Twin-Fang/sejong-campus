import '../entities/campus_event.dart';
import '../entities/campus_geometry.dart';

abstract interface class CampusRepository {
  Future<CampusGeometry> getGeometry();

  Future<CampusData> getCampus();

  Future<List<BuildingNotice>> getNotices(String building);
}
