import '../../domain/entities/academic.dart';

/// 평점은 소수점 둘째 자리까지 보인다.
String gradeText(num? value) => value?.toStringAsFixed(2) ?? '–';

/// 성적과 졸업 요건 줄에 보이는 답.
String gradesAnswer(AcademicResult result) {
  final total = result.graduation?.credits.where((credit) => credit.name == '총학점').firstOrNull;
  if (total != null) return total.lacking > 0 ? '졸업까지 ${creditText(total.lacking)}학점 남았어요' : '졸업 학점을 다 채웠어요';
  return result.averageGrade == null ? '아직 나온 성적이 없어요' : '평균 평점은 ${gradeText(result.averageGrade)}점이에요';
}

/// 3.0은 "3"으로 보인다.
String creditText(num? value) {
  if (value == null) return '–';
  return value == value.roundToDouble() ? '${value.round()}' : '$value';
}
