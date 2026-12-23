import 'package:dio/dio.dart';

import '../../../../core/network/dio_exception_mapper.dart';
import '../../domain/entities/notice.dart';
import '../../domain/entities/notice_category.dart';
import '../../domain/repositories/notice_repository.dart';
import '../datasources/notice_remote_data_source.dart';

class NoticeRepositoryImpl implements NoticeRepository {
  const NoticeRepositoryImpl(this._remote);

  final NoticeRemoteDataSource _remote;

  @override
  Future<List<Notice>> getNotices({NoticeCategory? category}) async {
    try {
      final models = await _remote.getNotices(category: category?.name.toUpperCase());
      return [for (final model in models) model.toEntity()];
    } on DioException catch (error, stackTrace) {
      Error.throwWithStackTrace(toAppException(error), stackTrace);
    }
  }
}
