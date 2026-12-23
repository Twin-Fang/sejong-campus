/// 평점은 소수점 둘째 자리까지 보인다.
String gradeText(num? value) => value?.toStringAsFixed(2) ?? '–';

/// 3.0은 "3"으로 보인다.
String creditText(num? value) {
  if (value == null) return '–';
  return value == value.roundToDouble() ? '${value.round()}' : '$value';
}
