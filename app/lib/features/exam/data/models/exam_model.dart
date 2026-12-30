import '../../domain/entities/exam.dart';

Exam examFromJson(Map<String, dynamic> json) => Exam(
  id: json['id'] as String,
  kind: ExamKind.values.firstWhere((kind) => kind.code == json['kind']),
  courseName: json['courseName'] as String,
  instructor: json['instructor'] as String,
  termName: json['termName'] as String,
  likeCount: json['likeCount'] as int? ?? 0,
  dislikeCount: json['dislikeCount'] as int? ?? 0,
  salesCount: json['salesCount'] as int? ?? 0,
  onSale: json['onSale'] as bool? ?? true,
  hidden: json['hidden'] as bool? ?? false,
  refundStatus: _refundStatus(json['refundStatus']),
);

ExamRefundStatus? _refundStatus(Object? code) =>
    ExamRefundStatus.values.where((status) => status.code == code).firstOrNull;

ExamFile examFileFromJson(Map<String, dynamic> json) => ExamFile(
  id: json['id'] as String,
  name: json['originalName'] as String,
  contentType: json['contentType'] as String,
  sizeBytes: json['sizeBytes'] as int,
);

ExamDetail examDetailFromJson(Map<String, dynamic> json) {
  final refund = json['refund'] as Map<String, dynamic>?;
  final until = refund?['until'] as String?;
  return ExamDetail(
    exam: examFromJson(json['exam'] as Map<String, dynamic>),
    description: json['description'] as String,
    mine: json['mine'] as bool,
    owned: json['owned'] as bool,
    liked: json['liked'] as bool,
    disliked: json['disliked'] as bool,
    hasPreview: json['hasPreview'] as bool,
    price: json['price'] as int,
    fileCount: json['fileCount'] as int,
    files: [for (final file in json['files'] as List) examFileFromJson(file as Map<String, dynamic>)],
    refundRequestDays: json['refundRequestDays'] as int? ?? 0,
    refundUntil: until == null ? null : DateTime.parse(until),
    refundStatus: _refundStatus(refund?['status']),
  );
}
