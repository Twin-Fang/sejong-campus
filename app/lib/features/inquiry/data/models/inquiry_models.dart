import '../../domain/entities/inquiry.dart';

const _states = {'OPEN': '보냈어요', 'IN_PROGRESS': '확인하고 있어요', 'DONE': '처리했어요'};

Inquiry inquiryFromJson(Map<String, dynamic> json) {
  final answer = json['answer'] as String?;
  final status = json['status'] as String;
  final answeredAt = json['answeredAt'] as String?;
  return Inquiry(
    id: json['id'] as String,
    type: InquiryType.values.firstWhere((type) => type.code == json['type']),
    content: json['content'] as String,
    stateLabel: answer == null ? _states[status]! : '답변이 왔어요',
    done: answer != null || status == 'DONE',
    images: [
      for (final image in (json['images'] as List).cast<Map<String, dynamic>>())
        (id: image['id'] as String, name: image['originalName'] as String, contentType: image['contentType'] as String),
    ],
    answer: answer,
    answeredAt: answeredAt == null ? null : DateTime.parse(answeredAt),
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
}

Inquiries inquiriesFromJson(Map<String, dynamic> json) => (
  items: [for (final item in (json['content'] as List).cast<Map<String, dynamic>>()) inquiryFromJson(item)],
  total: ((json['page'] as Map<String, dynamic>)['totalElements'] as num).toInt(),
);
