import '../../domain/entities/notice.dart';

/// 서버의 NoticeSummaryResponse 가운데 앱이 쓰는 값.
class NoticeModel {
  const NoticeModel({
    required this.id,
    required this.title,
    required this.source,
    required this.organization,
    required this.applyEnd,
  });

  factory NoticeModel.fromJson(Map<String, dynamic> json) => NoticeModel(
    id: json['id'] as String,
    title: json['title'] as String,
    source: json['source'] as String,
    organization: json['organization'] as String?,
    applyEnd: json['applyEnd'] as String?,
  );

  final String id;
  final String title;
  final String source;
  final String? organization;
  final String? applyEnd;

  Notice toEntity() => Notice(
    id: id,
    title: title,
    publisher: organization ?? source,
    applyEnd: applyEnd == null ? null : DateTime.parse(applyEnd!),
  );
}
