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
);

ExamFile examFileFromJson(Map<String, dynamic> json) => ExamFile(
  id: json['id'] as String,
  name: json['originalName'] as String,
  contentType: json['contentType'] as String,
  sizeBytes: json['sizeBytes'] as int,
);

ExamDetail examDetailFromJson(Map<String, dynamic> json) => ExamDetail(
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
);
