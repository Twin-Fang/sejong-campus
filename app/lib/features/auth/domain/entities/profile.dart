import 'departments.dart';

/// 지원 자격을 확인할 때 쓰는 값 세 가지의 질문과 화면 글. 첫 설정과 내 정보가 같이 쓴다.
/// 평점은 학교에서 받은 성적으로 채우고 내 정보에서 고치기만 한다. 나머지는 학생이 적는다.
enum ProfileField {
  gpa(
    title: '직전 학기 평점',
    why: '성적 조건이 있는 장학금에 지원할 수 있는지 확인할 때 필요해요.',
    ask: '직전 학기 평점이\n몇 점이에요?',
    placeholder: '예: 3.8',
    hint: '4.5 만점으로 적어 주세요.',
    iconPath: 'M5 19v-6M12 19V5M19 19v-9',
  ),
  language(
    title: '어학 점수',
    why: '교환학생이나 해외연수에 지원할 수 있는지 확인할 때 필요해요.',
    ask: '어떤 어학 점수가\n있어요?',
    placeholder: '예: 850',
    // 순서가 화면의 칩 순서다
    kinds: ['토익', '토플', '텝스'],
    iconPath: 'M12 4a8 8 0 1 0 0 16 8 8 0 0 0 0-16zM4 12h16M12 4c2.6 2.6 2.6 13.4 0 16M12 4c-2.6 2.6-2.6 13.4 0 16',
  ),
  secondMajor(
    title: '복수전공·부전공',
    why: '학과가 정해진 프로그램에 지원할 수 있는지 확인할 때 필요해요.',
    ask: '복수전공이나 부전공을\n하고 있어요?',
    placeholder: '학과 이름을 적어 보세요',
    kinds: ['복수전공', '부전공'],
    iconPath: 'M12 7c-2-1.6-4.6-2-7-1.6v12c2.4-.4 5 0 7 1.6 2-1.6 4.6-2 7-1.6v-12c-2.4-.4-5 0-7 1.6zM12 7v12',
  );

  const ProfileField({
    required this.title,
    required this.why,
    required this.ask,
    required this.placeholder,
    required this.iconPath,
    this.hint,
    this.kinds = const [],
  });

  // name으로 지으면 enum의 name(서버의 필드 이름)을 가린다
  /// 학생에게 넣어 달라고 묻는 값. 평점은 학교에서 받아서 묻지 않는다.
  static const asked = [language, secondMajor];

  final String title;
  final String why;
  final String ask;
  final String placeholder;
  final String iconPath;
  final String? hint;

  /// 값과 함께 고르는 칩. 없으면 빈 목록이다.
  final List<String> kinds;
}

/// 입력 칸에 적은 글과 고른 칩. 칩이 없는 항목은 [kind]가 빈 글이다.
class ProfileEntry {
  const ProfileEntry(this.value, [this.kind = '']);

  final String value;
  final String kind;

  /// 줄에 보이는 값: "3.8", "토익 850", "복수전공 · 컴퓨터공학과".
  String label(ProfileField field) => switch (field) {
    ProfileField.gpa => value,
    ProfileField.language => '$kind $value',
    ProfileField.secondMajor => '$kind · $value',
  };
}

const _maxScores = {'토익': 990, '토플': 120, '텝스': 600};

/// 저장해도 되면 null, 아니면 까닭. [major](주전공)를 알면 그 학과는 막는다.
String? checkProfileEntry(ProfileField field, ProfileEntry entry, {String? major}) {
  final ProfileEntry(:value, :kind) = entry;
  switch (field) {
    case ProfileField.gpa:
      final inRange = (double.tryParse(value) ?? 5) <= 4.5;
      if (inRange && RegExp(r'^\d\.\d{3,}$').hasMatch(value)) return '소수점 둘째 자리까지 적어 주세요.';
      return inRange && RegExp(r'^\d(\.\d{1,2})?$').hasMatch(value) ? null : '0부터 4.5 사이로 적어 주세요.';
    case ProfileField.language:
      if (kind.isEmpty || value.isEmpty) return '시험을 고르고 점수를 적어 주세요.';
      if (!RegExp(r'^\d+$').hasMatch(value)) return '점수는 숫자로 적어 주세요.';
      final max = _maxScores[kind]!;
      return num.parse(value) > max ? '0부터 $max 사이로 적어 주세요.' : null;
    case ProfileField.secondMajor:
      if (kind.isEmpty) return '복수전공인지 부전공인지 골라 주세요.';
      if (!isDepartment(value)) return '아래 목록에서 학과를 골라 주세요.';
      return value == major ? '주전공과 다른 학과를 골라 주세요.' : null;
  }
}
