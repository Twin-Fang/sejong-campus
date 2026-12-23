// 답 문장에서 날짜, 요일, 시각, 마감 표현을 찾는 규칙. 웹(web/lib/highlight.ts)과 같다.
final _when = RegExp(
  r'(?:\d{1,2}월 \d{1,2}일|오늘|내일|모레)(?: [월화수목금토일]요일)?(?: (?:오전|오후))?(?: \d{1,2}시(?: \d{1,2}분)?)?(?:까지|부터)?'
  r'|\d{1,2}시(?: \d{1,2}분)?(?:까지|부터)?',
);

/// 조각을 다시 이으면 원문과 같다. mark인 조각이 형광펜을 칠할 곳이다.
List<({String text, bool mark})> splitWhen(String text) {
  final pieces = <({String text, bool mark})>[];
  var end = 0;
  for (final match in _when.allMatches(text)) {
    if (match.start > end) {
      pieces.add((text: text.substring(end, match.start), mark: false));
    }
    pieces.add((text: match[0]!, mark: true));
    end = match.end;
  }
  if (end < text.length) pieces.add((text: text.substring(end), mark: false));
  return pieces;
}
