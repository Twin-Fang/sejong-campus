import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/datasources/saves_remote_data_source.dart';
import 'data/repositories/saves_repository_impl.dart';
import 'domain/repositories/saves_repository.dart';

// 로그인 여부를 저장 기능과 같이 가져다 쓰는 화면이 있어 함께 내보낸다
export '../../core/network/dio_provider.dart' show sessionTokenProvider;

final savesRepositoryProvider = Provider<SavesRepository>(
  (ref) => SavesRepositoryImpl(SavesRemoteDataSource(ref.watch(dioProvider))),
);
