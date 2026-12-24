// 판매 글은 커뮤니티 글이라 댓글, 신고, 차단, 이용 동의는 커뮤니티 것을 쓴다.
// ponytail: 커뮤니티 앱 화면(#339)이 들어오면 그쪽 댓글 코드로 합친다

/// 이름을 보여 주는 방법.
enum AuthorDisplay {
  anonymous('ANONYMOUS', '익명'),
  partial('PARTIAL', '반익명'),
  full('FULL', '이름 공개');

  const AuthorDisplay(this.code, this.label);

  final String code;
  final String label;
}

enum ReportReason {
  abuse('ABUSE', '욕설이나 비방이에요'),
  spam('SPAM', '광고나 도배예요'),
  privacy('PRIVACY', '개인정보가 들어 있어요'),
  sexual('SEXUAL', '음란하거나 불쾌해요'),
  other('OTHER', '다른 이유가 있어요');

  const ReportReason(this.code, this.label);

  final String code;
  final String label;
}

/// 신고하고 차단하는 대상. [path]는 커뮤니티 주소의 한 칸이다.
enum CommunityTarget {
  post('posts', '글'),
  comment('comments', '댓글');

  const CommunityTarget(this.path, this.label);

  final String path;
  final String label;
}

class MarketComment {
  const MarketComment({
    required this.id,
    required this.author,
    required this.postAuthor,
    required this.content,
    required this.deleted,
    required this.mine,
    required this.createdAt,
    required this.replies,
  });

  final String id;

  /// 지운 댓글은 작성자와 내용이 빈 글이다.
  final String author;
  final bool postAuthor;
  final String content;
  final bool deleted;
  final bool mine;
  final DateTime createdAt;
  final List<MarketComment> replies;
}

/// 장터를 쓰는 나. 올릴 이름을 미리 보여 주고 이용 동의를 확인한다.
class MarketSeller {
  const MarketSeller({required this.name, required this.admissionYear, required this.consented, this.major});

  final String name;
  final String admissionYear;
  final String? major;
  final bool consented;

  /// 올리기 전에 보여 주는 내 이름. 실제로 올린 글의 이름은 서버가 만든다.
  String labelFor(AuthorDisplay display) {
    if (display == AuthorDisplay.anonymous) return display.label;
    final shown = display == AuthorDisplay.full ? name : '${String.fromCharCode(name.runes.first)}**';
    return [if (admissionYear.isNotEmpty) '$admissionYear학번', ?major, shown].join(' ');
  }
}
