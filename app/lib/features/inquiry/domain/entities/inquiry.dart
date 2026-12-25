enum InquiryType {
  question('QUESTION', '문의'),
  bug('BUG', '오류 제보');

  const InquiryType(this.code, this.label);

  final String code;
  final String label;
}

/// 문의에 붙인 사진.
typedef InquiryImage = ({String id, String name, String contentType});

/// 오류 제보에 함께 보내는 정보. 화면에 보인 글자를 그대로 보내고, 알 수 없는 것은 null이다.
typedef InquiryEnvironment = ({String? client, String? device, String? screen});

typedef Inquiries = ({List<Inquiry> items, int total});

class Inquiry {
  const Inquiry({
    required this.id,
    required this.type,
    required this.content,
    required this.stateLabel,
    required this.done,
    required this.images,
    required this.answer,
    required this.answeredAt,
    required this.createdAt,
  });

  final String id;
  final InquiryType type;
  final String content;

  /// 학생이 보는 상태. 답변이 있으면 처리 상태와 상관없이 답변이 온 것이다.
  final String stateLabel;

  /// 답변을 더 기다리지 않아도 된다.
  final bool done;
  final List<InquiryImage> images;
  final String? answer;
  final DateTime? answeredAt;
  final DateTime createdAt;
}
