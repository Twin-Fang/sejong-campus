// 받아 둔 목록을 화면에서 거를 때 쓰는 규칙. 서버의 SearchText.java, 웹의 lib/searchText.ts와 결과가 같아야 한다
const _roman = {'Ⅰ': '1', 'Ⅱ': '2', 'Ⅲ': '3', 'Ⅳ': '4', 'ⅰ': '1', 'ⅱ': '2', 'ⅲ': '3', 'ⅳ': '4'};
final _romanSign = RegExp('[Ⅰ-Ⅳⅰ-ⅳ]');
final _wide = RegExp('[\uff01-\uff5e]');
final _subscript = RegExp('[\u2080-\u2089]');
final _three = RegExp('(?<![a-z])iii(?![a-z])');
final _two = RegExp('(?<![a-z])ii(?![a-z])');
final _four = RegExp('(?<![a-z])iv(?![a-z])');
// I는 영어 문장과 i5 같은 이름에도 있어 다른 말 바로 뒤에 혼자 있을 때만 숫자로 본다
final _one = RegExp(r"([가-힣][\s(-]*|[a-z]{2}\s+)i(?![a-z0-9'’-]|[/&][a-z])");
// C++와 C#을 C와 가리려고 영어 뒤의 +와 #은 남긴다
final _looseSign = RegExp(r'(?<![a-z]|[a-z]\+)[+#]');
final _spaces = RegExp(r'\s+');
// |는 이름과 연구분야처럼 다른 값을 이어 붙인 자리다. 치는 중인 ㅈ을 지우면 엉뚱한 것이 맞아서 자모(3131~3163)도 남긴다
final _others = RegExp('[^a-z0-9+#|\u00c0-\u04ff\u1100-\u11ff\u3040-\u30ff\u3131-\u3163\u4e00-\u9fff\uac00-\ud7a3]+');
final _needlessSpace = RegExp('(?<![0-9]) | (?![0-9])');
final _digit = RegExp(r'^[0-9]$');
final _singleLetterEnd = RegExp(r'^(.*[^a-z])?[a-z]$');

// Dart에는 유니코드 정규화(NFKC)가 없어 학교 자료에 나오는 전각 글자와 아래 첨자만 바꾼다
String _unifySigns(String value) => value
    .replaceAllMapped(_romanSign, (m) => _roman[m[0]]!)
    .replaceAllMapped(_wide, (m) => String.fromCharCode(m[0]!.codeUnitAt(0) - 0xfee0))
    .replaceAllMapped(_subscript, (m) => '${m[0]!.codeUnitAt(0) - 0x2080}')
    .toLowerCase()
    .replaceAll(_three, '3')
    .replaceAll(_two, '2')
    .replaceAll(_four, '4')
    .replaceAllMapped(_one, (m) => '${m[1]}1')
    .replaceAll(_looseSign, ' ');

// 숫자 사이에는 빈칸을 하나 남겨 "아이폰 7 128GB"의 7과 128이 한 숫자가 되지 않게 한다
String _removeOthers(String text) => text.replaceAll(_others, ' ').replaceAll(_needlessSpace, '');

String normalizeSearchText(String value) => _removeOthers(_unifySigns(value));

String _toPattern(String word) {
  if (word == 'i') return 'i|${_toPattern('1')}';
  // "프로그래밍 2"의 2가 연도에 든 2와 맞지 않게 한다
  if (_digit.hasMatch(word)) return '(?<![0-9])$word(?![0-9])';
  final escaped = word.replaceAll('+', r'\+');
  return _singleLetterEnd.hasMatch(word) ? '$escaped(?![+#])' : escaped;
}

/// 검색어의 낱말이 값들 안에 모두 들어 있는지 보는 함수를 준다. 검색어가 비면 모두 맞고, 기호뿐이면 아무것도 맞지 않는다.
bool Function(List<String> values) searchMatcher(String query) {
  if (query.trim().isEmpty) return (_) => true;
  final patterns = [
    for (final word in _unifySigns(query).replaceAll('|', ' ').split(_spaces))
      if (_removeOthers(word) case final cleaned when cleaned.isNotEmpty) RegExp(_toPattern(cleaned)),
  ];
  return (values) {
    final text = normalizeSearchText(values.join('|'));
    return patterns.isNotEmpty && patterns.every((pattern) => pattern.hasMatch(text));
  };
}
