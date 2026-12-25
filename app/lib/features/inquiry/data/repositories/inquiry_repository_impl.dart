import 'dart:typed_data';

import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/inquiry.dart';
import '../../domain/repositories/inquiry_repository.dart';
import '../datasources/inquiry_remote_data_source.dart';
import '../models/inquiry_models.dart';

class InquiryRepositoryImpl implements InquiryRepository {
  const InquiryRepositoryImpl(this._remote);

  final InquiryRemoteDataSource _remote;

  @override
  Future<Inquiries> getInquiries(int size) =>
      guardRequest(() async => inquiriesFromJson(await _remote.getInquiries(size)));

  @override
  Future<Inquiry> getInquiry(String id) => guardRequest(() async => inquiryFromJson(await _remote.getInquiry(id)));

  @override
  Future<String> send({
    required InquiryType type,
    required String content,
    required List<String> imageIds,
    required InquiryEnvironment? environment,
  }) => guardRequest(
    () async =>
        (await _remote.create({
              'type': type.code,
              'content': content,
              'imageFileIds': imageIds,
              if (environment != null)
                'environment': {
                  // 관리자가 웹의 브라우저와 구분하게 앞에 적는다
                  'client': '앱 ${environment.client}',
                  'device': environment.device,
                  'screen': environment.screen,
                },
            }))['id']
            as String,
  );

  @override
  Future<String> uploadImage(String path, String name) =>
      guardRequest(() async => (await _remote.uploadImage(path, name))['id'] as String);

  @override
  Future<Uint8List> getImage(String inquiryId, String imageId) =>
      guardRequest(() => _remote.getImage(inquiryId, imageId));
}
