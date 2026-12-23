/// 마감과 수업은 한국 시각으로 센다. 기기의 시간대를 따르지 않는다.
DateTime seoulNow() => DateTime.now().toUtc().add(const Duration(hours: 9));

/// 평점은 소수점 둘째 자리까지 보인다.
String gradeText(num? value) => value?.toStringAsFixed(2) ?? '–';

/// 3.0은 "3"으로 보인다.
String creditText(num? value) {
  if (value == null) return '–';
  return value == value.roundToDouble() ? '${value.round()}' : '$value';
}

/// 점수는 반올림해서 세 자리마다 쉼표를 찍는다.
String pointsText(num value) => '${value.round()}'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');
