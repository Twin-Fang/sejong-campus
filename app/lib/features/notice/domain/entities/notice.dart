class Notice {
  const Notice({required this.id, required this.title, required this.publisher, required this.applyEnd});

  final String id;
  final String title;
  final String publisher;

  /// 신청 마감일. 마감이 없거나 모르면 null이다.
  final DateTime? applyEnd;
}
