import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/datasources/community_remote_data_source.dart';
import 'data/repositories/community_repository_impl.dart';
import 'domain/repositories/community_repository.dart';

final communityRepositoryProvider = Provider<CommunityRepository>(
  (ref) => CommunityRepositoryImpl(CommunityRemoteDataSource(ref.watch(dioProvider))),
);
