/// [date]와 [meal]은 날마다 바뀌는 식단에만 있고, 늘 파는 메뉴는 null이다.
class CafeteriaMenu {
  const CafeteriaMenu({required this.name, required this.price, this.date, this.meal});

  final DateTime? date;
  final String? meal;
  final String name;
  final String price;
}

class Cafeteria {
  const Cafeteria({
    required this.name,
    required this.building,
    required this.floor,
    required this.semesterHours,
    required this.vacationHours,
    required this.menus,
  });

  final String name;

  /// 지도의 건물 이름과 같다.
  final String building;
  final String floor;
  final String semesterHours;
  final String vacationHours;
  final List<CafeteriaMenu> menus;
}
