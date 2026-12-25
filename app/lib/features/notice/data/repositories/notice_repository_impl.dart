import 'package:dio/dio.dart';

import '../../domain/entities/notice.dart';
import '../../domain/entities/notice_category.dart';
import '../../domain/entities/notice_detail.dart';
import '../../domain/repositories/notice_repository.dart';
import '../datasources/notice_remote_data_source.dart';
import '../models/notice_model.dart';
import 'guard_request.dart';

class NoticeRepositoryImpl implements NoticeRepository {
  const NoticeRepositoryImpl(this._remote);

  final NoticeRemoteDataSource _remote;

  @override
  Future<NoticePage> getNotices({NoticeCategory? category, required int page}) => guardRequest(() async {
    final json = await _remote.getNotices(category?.name.toUpperCase(), page);
    return (
      items: [for (final row in json['content'] as List) noticeFromJson(row as Map<String, dynamic>)],
      hasMore: page + 1 < ((json['page'] as Map<String, dynamic>)['totalPages'] as int),
    );
  });

  @override
  Future<NoticeDetail> getNotice(String id, {required bool loggedIn}) => guardRequest(() async {
    final mine = loggedIn ? _eligibility(id) : Future<Map<String, dynamic>?>.value();
    final notice = await _remote.getNotice(id);
    return noticeDetailFromJson(notice, await mine);
  });

  @override
  Future<List<Notice>> getSimilar(String id) => guardRequest(
    () async => [for (final row in await _remote.getSimilar(id)) noticeFromJson(row as Map<String, dynamic>)],
  );

  // 판정만 실패해도 상세는 연다
  Future<Map<String, dynamic>?> _eligibility(String id) async {
    try {
      return await _remote.getEligibility(id);
    } on DioException {
      return null;
    }
  }

  @override
  Future<void> recordView(String id) async {
    try {
      await _remote.putView(id);
    } on DioException {
      // 기록은 화면과 상관없어 알리지 않는다
    }
  }
}
