/// 건물 안의 카페, 편의점 같은 편의시설. [building]은 지도의 건물 이름과 같다.
class CampusFacility {
  const CampusFacility({
    required this.name,
    required this.category,
    required this.building,
    required this.floor,
    this.phone,
  });

  final String name;
  final String category;
  final String building;
  final String floor;
  final String? phone;
}
