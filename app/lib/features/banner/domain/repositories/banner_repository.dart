import '../entities/app_banner.dart';

/// 우리가 거는 배너. 로그인하지 않아도 볼 수 있다. 실패하면 AppException을 던진다.
abstract interface class BannerRepository {
  /// 지금 걸린 배너를 보일 순서대로 준다.
  Future<List<AppBanner>> getBanners(BannerPlace place);

  /// 보인 횟수와 누른 횟수만 센다. 누가 봤는지는 남지 않는다.
  Future<void> addImpression(String id);

  Future<void> addClick(String id);
}
