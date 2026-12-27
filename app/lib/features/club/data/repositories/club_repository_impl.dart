import 'dart:typed_data';

import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/club.dart';
import '../../domain/repositories/club_repository.dart';
import '../datasources/club_remote_data_source.dart';
import '../models/club_model.dart';

class ClubRepositoryImpl implements ClubRepository {
  const ClubRepositoryImpl(this._remote);

  final ClubRemoteDataSource _remote;

  @override
  Future<List<ClubSummary>> getClubs() => guardRequest(
    () async => [for (final row in await _remote.getClubs()) clubSummaryFromJson(row as Map<String, dynamic>)],
  );

  @override
  Future<Club> getClub(String id) => guardRequest(() async => clubFromJson(await _remote.getClub(id)));

  @override
  Future<MyClubs> getMine() => guardRequest(() async => myClubsFromJson(await _remote.getMine()));

  @override
  Future<void> setSaved(String id, {required bool saved}) =>
      guardRequest(() => saved ? _remote.putSaved(id) : _remote.deleteSaved(id));

  @override
  Future<void> apply({required String? clubId, required ClubGrade? grade, required String evidence}) =>
      guardRequest(() => _remote.postApplication({'clubId': clubId, 'grade': grade?.code, 'evidence': evidence}));

  @override
  Future<Club> getManaged(String id) => guardRequest(() async => clubFromJson(await _remote.getManaged(id)));

  @override
  Future<void> introduce(String id, ClubIntroductionDraft draft) =>
      guardRequest(() => _remote.putIntroduction(id, introductionJson(draft)));

  @override
  Future<void> savePost(String id, String? postId, ClubPostDraft draft) => guardRequest(
    () => postId == null ? _remote.createPost(id, postJson(draft)) : _remote.updatePost(id, postId, postJson(draft)),
  );

  @override
  Future<void> deletePost(String id, String postId) => guardRequest(() => _remote.deletePost(id, postId));

  @override
  Future<void> transfer(String id, String code) => guardRequest(() => _remote.postTransfer(id, code));

  @override
  Future<ClubMembers> getMembers(String id) =>
      guardRequest(() async => clubMembersFromJson(await _remote.getMembers(id)));

  @override
  Future<ClubMembersAdded> addMembers(String id, List<String> studentIds) =>
      guardRequest(() async => clubMembersAddedFromJson(await _remote.postMembers(id, studentIds)));

  @override
  Future<void> removeMember(String id, String personId) => guardRequest(() => _remote.deleteMember(id, personId));

  @override
  Future<void> leave(String id) => guardRequest(() => _remote.deleteMember(id, 'me'));

  @override
  Future<List<ClubChatRoom>> getChatRooms(String id) => guardRequest(
    () async => [for (final row in await _remote.getChatRooms(id)) clubChatRoomFromJson(row as Map<String, dynamic>)],
  );

  @override
  Future<void> createChatRoom(String id, String name) => guardRequest(() => _remote.postChatRoom(id, name));

  @override
  Future<void> renameChatRoom(String id, String roomId, String name) =>
      guardRequest(() => _remote.putChatRoom(id, roomId, name));

  @override
  Future<void> deleteChatRoom(String id, String roomId) => guardRequest(() => _remote.deleteChatRoom(id, roomId));

  @override
  Future<String> enterChatRoom(String id, String roomId) =>
      guardRequest(() async => (await _remote.enterChatRoom(id, roomId))['id'] as String);

  @override
  Future<String> uploadLogo(String fileName, Uint8List bytes) => _upload('CLUB_LOGO', fileName, bytes);

  @override
  Future<String> uploadPostImage(String fileName, Uint8List bytes) => _upload('CLUB_POST_IMAGE', fileName, bytes);

  Future<String> _upload(String purpose, String fileName, Uint8List bytes) =>
      guardRequest(() async => (await _remote.uploadImage(purpose, fileName, bytes))['id'] as String);
}
