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

/// 화면에 보이는 얼굴. 올린 사진([photo], 서버의 주소)이 있으면 사진을, 없으면 고른 [character]를 보인다.
typedef ProfileFace = ({Avatar character, String? photo});

const ProfileFace gateFace = (character: Avatar.gate, photo: null);

/// 서버의 avatar와 photoUrl. 사진이 생기기 전 버전의 서버는 photoUrl을 주지 않는다.
ProfileFace faceOf(Object? code, Object? photo) => (character: Avatar.of(code), photo: photo as String?);
