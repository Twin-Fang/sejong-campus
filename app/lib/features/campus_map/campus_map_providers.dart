import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/datasources/campus_remote_data_source.dart';
import 'data/repositories/campus_repository_impl.dart';
import 'domain/repositories/campus_repository.dart';

/// 인터페이스와 구현을 잇는 유일한 곳. presentation은 이 파일만 보고 data를 모른다.
final campusRepositoryProvider = Provider<CampusRepository>(
  (ref) => CampusRepositoryImpl(CampusRemoteDataSource(ref.watch(dioProvider))),
);
