import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/app_banner.dart';
import '../../domain/repositories/banner_repository.dart';
import '../datasources/banner_remote_data_source.dart';

class BannerRepositoryImpl implements BannerRepository {
  const BannerRepositoryImpl(this._remote);

  final BannerRemoteDataSource _remote;

  @override
  Future<List<AppBanner>> getBanners(BannerPlace place) => guardRequest(
    () async => [
      for (final row in (await _remote.getBanners(place.code)).cast<Map<String, dynamic>>())
        (
          id: row['id'] as String,
          smallText: row['smallText'] as String,
          title: row['title'] as String,
          art: BannerArt.values.byName((row['art'] as String).toLowerCase()),
          imageUrl: row['imageUrl'] as String?,
          url: row['url'] as String,
        ),
    ],
  );

  @override
  Future<void> addImpression(String id) => guardRequest(() => _remote.addImpression(id));

  @override
  Future<void> addClick(String id) => guardRequest(() => _remote.addClick(id));
}
