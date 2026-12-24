import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../campus_map_providers.dart';
import '../../domain/entities/campus_event.dart';
import '../../domain/entities/campus_facility.dart';
import '../../domain/entities/campus_geometry.dart';

/// 서버와 상관없이 늘 그릴 수 있는 지도 자료.
final campusGeometryProvider = FutureProvider<CampusGeometry>(
  (ref) => ref.watch(campusRepositoryProvider).getGeometry(),
);

/// 행사와 건물별 공지 수. 누구에게나 같은 공개 자료다.
final campusProvider = FutureProvider.autoDispose<CampusData>((ref) => ref.watch(campusRepositoryProvider).getCampus());

final facilitiesProvider = FutureProvider.autoDispose<List<CampusFacility>>(
  (ref) => ref.watch(campusRepositoryProvider).getFacilities(),
);

final buildingNoticesProvider = FutureProvider.autoDispose.family<List<BuildingNotice>, String>(
  (ref, building) => ref.watch(campusRepositoryProvider).getNotices(building),
);
