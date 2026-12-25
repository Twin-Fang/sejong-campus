enum BlockKind { title, lead, heading, subheading, paragraph, item, cell }

/// 문단 안의 글 한 도막. [href]가 있으면 링크다.
typedef DocumentText = ({String text, bool isBold, String? href});

/// 문서의 한 덩어리.
class DocumentBlock {
  const DocumentBlock(this.kind, this.texts, {this.label = '', this.anchor, this.isFirst = false});

  final BlockKind kind;
  final List<DocumentText> texts;

  /// 목록이면 앞에 붙는 번호나 점, 표의 칸이면 그 열의 이름.
  final String label;

  /// 목차가 가리키는 이름.
  final String? anchor;

  /// 표에서 줄의 첫 칸.
  final bool isFirst;
}
