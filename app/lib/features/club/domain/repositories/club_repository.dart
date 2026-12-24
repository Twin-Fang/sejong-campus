import 'dart:typed_data';

import '../entities/club.dart';

/// 동아리의 약속. 실패하면 AppException을 던진다.
abstract interface class ClubRepository {
  Future<List<ClubSummary>> getClubs();

  Future<Club> getClub(String id);

  Future<MyClubs> getMine();

  Future<void> setSaved(String id, {required bool saved});

  Future<void> apply({required String? clubId, required String role, required String evidence});

  /// 숨긴 글까지 담은 동아리. 운영진만 받는다.
  Future<Club> getManaged(String id);

  Future<void> introduce(String id, ClubIntroductionDraft draft);

  /// [postId]가 null이면 새 글이다.
  Future<void> savePost(String id, String? postId, ClubPostDraft draft);

  Future<void> deletePost(String id, String postId);

  Future<void> transfer(String id, String code);

  /// 올린 파일의 id를 돌려준다.
  Future<String> uploadLogo(String fileName, Uint8List bytes);

  Future<String> uploadPostImage(String fileName, Uint8List bytes);
}
