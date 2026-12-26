import 'dart:typed_data';

import '../entities/emoticon.dart';

/// 채팅 이모티콘. 실패하면 AppException을 던진다.
abstract interface class EmoticonRepository {
  Future<EmoticonPackPage> getPacks(EmoticonSort sort, int page);

  /// 내려간 묶음은 받은 학생만 본다. 아니면 상태 코드가 410이다.
  Future<EmoticonPack> getPack(String id);

  /// 채팅에서 쓸 수 있는 묶음. 기본 묶음 다음에 내가 정한 순서대로다.
  Future<List<EmoticonPack>> getUsable();

  Future<void> receive(String id);

  Future<void> remove(String id);

  /// 받은 묶음의 순서를 바꾼다.
  Future<void> reorder(List<String> ids);

  Future<List<MyEmoticonPack>> getApplications();

  /// 올린 파일의 id와 주소.
  Future<({String id, String url})> uploadImage(String fileName, Uint8List bytes);

  /// [id]가 null이면 새로 신청한다.
  Future<void> apply(String? id, EmoticonPackDraft draft);

  /// 공개한 묶음이면 내리고, 공개하기 전이면 신청을 지운다.
  Future<void> takeDown(String id);
}
