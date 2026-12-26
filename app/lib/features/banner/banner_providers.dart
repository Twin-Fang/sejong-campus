import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/datasources/banner_remote_data_source.dart';
import 'data/repositories/banner_repository_impl.dart';
import 'domain/entities/app_banner.dart';
import 'domain/repositories/banner_repository.dart';

final bannerRepositoryProvider = Provider<BannerRepository>(
  (ref) => BannerRepositoryImpl(BannerRemoteDataSource(ref.watch(dioProvider))),
);

final bannersProvider = FutureProvider.autoDispose.family<List<AppBanner>, BannerPlace>(
  (ref, place) => ref.watch(bannerRepositoryProvider).getBanners(place),
);
