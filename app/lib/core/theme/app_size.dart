/// 여러 곳에서 같이 쓰는 그림과 선의 크기.
abstract final class AppSize {
  /// 캐릭터: 머리줄, 내 정보의 줄, 공개 프로필.
  static const avatarHeader = 36.0;
  static const avatarRow = 56.0;
  static const avatarLarge = 112.0;

  /// 캐릭터의 모서리와 안쪽 여백(크기에 대한 비율). 원으로 자르면 N, E, 정문이 잘린다.
  static const avatarRadius = .24;
  static const avatarInset = .06;

  /// 전체 메뉴와 바로가기의 색 아이콘, 그리고 줄 앞의 선 아이콘.
  static const menuIcon = 32.0;
  static const rowIcon = 24.0;

  /// 고른 것을 두르는 선.
  static const selectedStroke = 3.0;
}
