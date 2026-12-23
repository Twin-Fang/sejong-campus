/// 캠퍼스 가운데 기준 미터. 동쪽이 +x, 남쪽이 +z다.
typedef MapPoint = (double x, double z);

/// 지붕 꼭짓점. h는 땅에서 잰 높이(미터)다.
typedef RoofPoint = (double x, double z, double h);

/// 건물의 덩어리 하나(저층부, 고층부, 탑). 바닥 윤곽을 [from]에서 [to]까지 세운다.
class CampusBlock {
  const CampusBlock({required this.footprint, required this.from, required this.to, required this.roof});

  final List<MapPoint> footprint;
  final double from;
  final double to;

  /// 덩어리 위에 솟은 지붕의 삼각형들.
  final List<List<RoofPoint>> roof;
}

class CampusBuilding {
  const CampusBuilding({required this.name, required this.number, required this.blocks});

  /// 이름이 없는 건물은 빈 글이고 고를 수 없다.
  final String name;

  /// 학교 캠퍼스 맵의 건물 번호. 없는 건물도 있다.
  final int? number;
  final List<CampusBlock> blocks;
}

enum MarkKind { station, gate, place }

/// 길잡이 표시(역, 문).
typedef MapMark = ({MapPoint at, String label, MarkKind kind});

/// 서버와 상관없는 고정 지도 자료.
class CampusGeometry {
  const CampusGeometry({
    required this.boundary,
    required this.context,
    required this.green,
    required this.water,
    required this.field,
    required this.roads,
    required this.lanes,
    required this.walks,
    required this.steps,
    required this.marks,
    required this.buildings,
  });

  final List<MapPoint> boundary;

  /// 학교 밖 건물의 윤곽.
  final List<List<MapPoint>> context;
  final List<List<MapPoint>> green;
  final List<List<MapPoint>> water;
  final List<MapPoint> field;
  final List<({double width, List<MapPoint> points})> roads;
  final List<List<MapPoint>> lanes;
  final List<List<MapPoint>> walks;
  final List<List<MapPoint>> steps;
  final List<MapMark> marks;
  final List<CampusBuilding> buildings;
}
