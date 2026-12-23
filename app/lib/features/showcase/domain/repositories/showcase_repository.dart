import 'dart:typed_data';

import '../entities/showcase.dart';

/// 학생 앱·사이트 모음의 약속. 기록 두 가지를 빼고, 실패하면 AppException을 던진다.
abstract interface class ShowcaseRepository {
  Future<ShowcaseList> getShowcases();

  Future<Showcase> getShowcase(String id);

  /// 광고가 화면에 보였다는 기록. 실패해도 던지지 않는다.
  Future<void> recordImpression(String adId);

  /// 광고를 눌렀다는 기록. 실패해도 던지지 않는다.
  Future<void> recordClick(String adId);

  Future<List<MyShowcase>> getMine();

  /// 올린 파일의 id를 돌려준다.
  Future<String> uploadImage(String fileName, Uint8List bytes);

  /// [id]가 null이면 새로 신청한다.
  Future<void> save(String? id, ShowcaseDraft draft);

  Future<void> delete(String id);
}
