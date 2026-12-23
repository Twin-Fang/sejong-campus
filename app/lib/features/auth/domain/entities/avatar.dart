/// 고를 수 있는 캐릭터. 서버의 값([code])은 이름을 대문자로 쓴 것이다. 순서가 고르는 창의 순서다.
enum Avatar {
  gate('정문'),
  s('S'),
  e('E'),
  j('J'),
  o('O'),
  n('N'),
  g('G');

  const Avatar(this.label);

  /// 화면 낭독기가 읽는 이름.
  final String label;

  String get code => name.toUpperCase();

  String get asset => 'assets/avatars/$code.webp';

  /// 모르는 값과 없는 값은 정문이다.
  static Avatar of(Object? code) => values.firstWhere((avatar) => avatar.code == code, orElse: () => gate);
}
