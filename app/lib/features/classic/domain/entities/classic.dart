import '../../../../core/search_text.dart';

/// 책마다 두 번까지 응시한다. retry는 한 번 떨어져 마지막 기회가 남은 책, usedUp은 두 번 모두 본 책이다.
enum BookState { fresh, retry, reserved, certified, usedUp }

/// [lastScore]는 떨어진 시험의 점수다. 학교가 적지 않았으면 null이다.
typedef ClassicBook = ({String code, String title, String? author, String area, BookState state, int? lastScore});

/// 시험 한 번. 학교가 신청을 막았으면 [id]가 null이다.
typedef ClassicExam = ({String? id, DateTime date, String start, String place, int applied, int capacity});

/// [id]는 학교의 예약번호다. 시험 당일에는 취소할 수 없다.
typedef ClassicReservation = ({
  String? id,
  String title,
  DateTime date,
  String start,
  String end,
  String place,
  bool cancelable,
});

typedef ClassicArea = ({String name, int required, int certified});

typedef ClassicProgress = ({List<ClassicArea> areas, List<ClassicReservation> reservations});

extension ClassicBookPick on ClassicBook {
  bool get isPickable => state == BookState.fresh || state == BookState.retry;
}

extension ClassicExamOpen on ClassicExam {
  bool get isOpen => id != null && applied < capacity;
}

extension ClassicAreaLeft on ClassicArea {
  int get left => certified >= required ? 0 : required - certified;
}

const _initials = 'ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ';
final _marks = RegExp(r'[^\p{L}\p{N}]', unicode: true);
final _initialsOnly = RegExp(r'^[ㄱ-ㅎ]+$');

String _flatten(String text) => text.toLowerCase().replaceAll(_marks, '');

String _initialsOf(String text) => String.fromCharCodes(
  text.codeUnits.map((unit) {
    final index = unit - 0xAC00;
    return index >= 0 && index < 11172 ? _initials.codeUnitAt(index ~/ 588) : unit;
  }),
);

/// 제목이나 저자에 [query]가 들어 있는 책. 띄어쓰기와 문장부호는 보지 않고, 초성만 적으면 초성으로 찾는다.
List<ClassicBook> searchBooks(List<ClassicBook> books, String query) {
  final word = _flatten(query);
  if (word.isEmpty) return const [];
  final byInitials = _initialsOnly.hasMatch(word);
  final matches = byInitials
      ? (List<String> values) => values.any((text) => _initialsOf(_flatten(text)).contains(word))
      : searchMatcher(query);
  final found = books.where((book) => matches([book.title, book.author ?? '']));
  return [...sortByTitle(found.where((b) => b.isPickable)), ...sortByTitle(found.where((b) => !b.isPickable))];
}

List<ClassicBook> sortByTitle(Iterable<ClassicBook> books) =>
    books.toList()..sort((a, b) => a.title.compareTo(b.title));
