import '../../classroom/presentation/classroom_labels.dart';
import '../domain/entities/classic.dart';

const toscUrl = 'https://tosc.sejong.ac.kr/ko/score/exam_ibt';

const _shortNames = {'서양의 역사와 사상': '서양', '동양의 역사와 사상': '동양', '동서양의 문학': '문학', '과학 사상': '과학'};

/// 탭에 한 줄로 들어가게 줄인 영역 이름.
String areaLabel(String name) => _shortNames[name] ?? name;

/// 1월 22일(금)
String dateLabel(DateTime date) => '${date.month}월 ${date.day}일(${weekdayLabel(date)})';

/// 고를 수 없는 까닭이나 지난 점수. 처음 보는 책은 없다.
String? bookNote(ClassicBook book) => switch (book.state) {
  BookState.fresh => null,
  BookState.retry => book.lastScore == null ? '한 번 응시했어요' : '지난번 ${book.lastScore}점',
  BookState.reserved => '이미 예약했어요',
  BookState.certified => '이미 인증했어요',
  BookState.usedUp => '두 번 모두 봤어요',
};
