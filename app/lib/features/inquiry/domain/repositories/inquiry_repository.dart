import 'dart:typed_data';

import '../entities/inquiry.dart';

/// 문의와 오류 제보. 실패하면 AppException을 던진다.
abstract interface class InquiryRepository {
  /// 새것부터 [size]건을 받는다.
  Future<Inquiries> getInquiries(int size);

  Future<Inquiry> getInquiry(String id);

  /// 보낸 문의의 id를 돌려준다. [environment]는 오류 제보에만 있다.
  Future<String> send({
    required InquiryType type,
    required String content,
    required List<String> imageIds,
    required InquiryEnvironment? environment,
  });

  /// 사진은 고르는 대로 올리고, 문의를 보낼 때 id로 붙인다.
  Future<String> uploadImage(String path, String name);

  Future<Uint8List> getImage(String inquiryId, String imageId);
}
