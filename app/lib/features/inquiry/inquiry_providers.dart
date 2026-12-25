import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/datasources/inquiry_remote_data_source.dart';
import 'data/repositories/inquiry_repository_impl.dart';
import 'domain/repositories/inquiry_repository.dart';

/// 인터페이스와 구현을 잇는 유일한 곳. presentation은 이 파일만 보고 data를 모른다.
final inquiryRepositoryProvider = Provider<InquiryRepository>(
  (ref) => InquiryRepositoryImpl(InquiryRemoteDataSource(ref.watch(dioProvider))),
);
