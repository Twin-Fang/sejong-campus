import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/datasources/feed_remote_data_source.dart';
import 'data/repositories/feed_repository_impl.dart';
import 'domain/repositories/feed_repository.dart';

final feedRepositoryProvider = Provider<FeedRepository>(
  (ref) => FeedRepositoryImpl(FeedRemoteDataSource(ref.watch(dioProvider))),
);
