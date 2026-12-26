import 'dart:typed_data';

import '../../../community/data/models/community_models.dart' show listFromJson;
import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/student_news.dart';
import '../../domain/repositories/student_news_repository.dart';
import '../datasources/student_news_remote_data_source.dart';
import '../models/student_news_model.dart';

class StudentNewsRepositoryImpl implements StudentNewsRepository {
  const StudentNewsRepositoryImpl(this._remote);

  final StudentNewsRemoteDataSource _remote;

  @override
  Future<List<StudentNews>> getLive() => _list('');

  @override
  Future<List<StudentNews>> getSaved() => _list('/saved');

  Future<List<StudentNews>> _list(String path) =>
      guardRequest(() async => listFromJson(await _remote.getList(path), studentNewsFromJson));

  @override
  Future<StudentNews> getOne(String id) =>
      guardRequest(() async => studentNewsFromJson(await _remote.getOne(_path(id))));

  @override
  Future<List<MyStudentNews>> getMine() =>
      guardRequest(() async => listFromJson(await _remote.getList('/mine'), myStudentNewsFromJson));

  @override
  Future<MyStudentNews> getMyOne(String id) =>
      guardRequest(() async => myStudentNewsFromJson(await _remote.getOne('/mine${_path(id)}')));

  @override
  Future<Uint8List> getPoster(String path) => guardRequest(() => _remote.getPoster(path));

  @override
  Future<String> uploadPoster(Uint8List bytes) =>
      guardRequest(() async => (await _remote.upload(bytes))['id'] as String);

  @override
  Future<String> save(String? id, StudentNewsInput input) => guardRequest(() async {
    final body = studentNewsRequestJson(input);
    if (id == null) return (await _remote.create(body))['id'] as String;
    await _remote.put(_path(id), body);
    return id;
  });

  @override
  Future<void> takeDown(String id) => guardRequest(() => _remote.put('${_path(id)}/take-down'));

  @override
  Future<void> delete(String id) => guardRequest(() => _remote.delete(_path(id)));

  @override
  Future<void> setSaved(String id, {required bool saved}) =>
      guardRequest(() => saved ? _remote.put('${_path(id)}/save') : _remote.delete('${_path(id)}/save'));

  @override
  Future<void> report(String id, StudentNewsReportReason reason) =>
      guardRequest(() => _remote.put('${_path(id)}/report', {'reason': reason.code}));

  // 소식의 번호는 알림과 주소에서 올 수 있다
  String _path(String id) => '/${Uri.encodeComponent(id)}';
}
