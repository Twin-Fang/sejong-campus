/// 배너를 거는 자리. 서버의 값([code])은 이름을 대문자로 쓴 것이다.
enum BannerPlace {
  home,
  promotions;

  String get code => name.toUpperCase();
}

/// 그림을 올리지 않은 배너의 캐릭터와 바탕.
enum BannerArt { pink, yellow, blue, purple }

/// 우리가 거는 배너 하나. [url]은 "/"로 시작하는 우리 화면이거나 https 주소다. [smallText]는 비어 있을 수 있다.
typedef AppBanner = ({String id, String smallText, String title, BannerArt art, String? imageUrl, String url});
