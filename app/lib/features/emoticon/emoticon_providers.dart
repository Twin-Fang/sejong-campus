import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/datasources/emoticon_remote_data_source.dart';
import 'data/repositories/emoticon_repository_impl.dart';
import 'domain/repositories/emoticon_repository.dart';

/// 인터페이스와 구현을 잇는 유일한 곳.
final emoticonRepositoryProvider = Provider<EmoticonRepository>(
  (ref) => EmoticonRepositoryImpl(EmoticonRemoteDataSource(ref.watch(dioProvider))),
);
