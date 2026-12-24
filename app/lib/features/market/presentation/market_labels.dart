import '../../../core/format.dart';

String priceText(int price) => price == 0 ? '나눔' : '${commaText(price)}원';

/// 올린 때: "방금", "5분 전", "3시간 전", "12월 20일"
String agoText(DateTime at) {
  final minutes = DateTime.now().difference(at).inMinutes;
  if (minutes < 1) return '방금';
  if (minutes < 60) return '$minutes분 전';
  if (minutes < 1440) return '${minutes ~/ 60}시간 전';
  // 기기 시간대와 상관없이 한국 날짜로 보인다
  final seoul = at.toUtc().add(const Duration(hours: 9));
  return '${seoul.month}월 ${seoul.day}일';
}
