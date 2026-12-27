import 'dart:typed_data';

import '../../../community/domain/entities/moderation.dart';
import '../../../notice/data/repositories/guard_request.dart';
import '../../domain/entities/chat.dart';
import '../../domain/repositories/chat_repository.dart';
import '../datasources/chat_remote_data_source.dart';
import '../models/chat_models.dart';

class ChatRepositoryImpl implements ChatRepository {
  const ChatRepositoryImpl(this._remote);

  final ChatRemoteDataSource _remote;

  // 서버가 한 번에 주는 가장 큰 수다
  @override
  Future<List<ChatRoom>> getRooms(ChatDomain? domain) => guardRequest(() async {
    final page = await _remote.get('', {'domain': ?domain?.name.toUpperCase(), 'size': 100});
    return [for (final row in (page['content'] as List).cast<Map<String, dynamic>>()) chatRoomFromJson(row)];
  });

  @override
  Future<bool> hasUnread() => guardRequest(() async => ((await _remote.get('/unread-count'))['count'] as int) > 0);

  @override
  Future<ChatRoomDetail> getRoom(String roomId) =>
      guardRequest(() async => chatRoomDetailFromJson(await _remote.get(_room(roomId))));

  @override
  Future<ChatPage> getMessages(String roomId, {int? beforeSeq, int? afterSeq, int? size}) => guardRequest(
    () async => chatPageFromJson(
      await _remote.get('${_room(roomId)}/messages', {'beforeSeq': ?beforeSeq, 'afterSeq': ?afterSeq, 'size': ?size}),
    ),
  );

  @override
  Future<ChatMessage> send(String roomId, OutgoingMessage message) => guardRequest(
    () async => chatMessageFromJson(
      await _remote.post('${_room(roomId)}/messages', {
        'clientMessageId': message.clientMessageId,
        'content': message.content,
        'fileIds': [...message.uploadedIds.take(message.photos.length)],
        'documentIds': [...message.uploadedIds.skip(message.photos.length)],
        'replyToId': message.reply?.id,
        'emoticonId': message.emoticon?.id,
      }),
    ),
  );

  @override
  Future<String> uploadPhoto(PickedFile photo) => _upload('CHAT_IMAGE', photo);

  @override
  Future<String> uploadDocument(PickedFile document) => _upload('CHAT_FILE', document);

  Future<String> _upload(String purpose, PickedFile file) =>
      guardRequest(() async => (await _remote.upload(purpose, file.name, file.bytes))['id'] as String);

  @override
  Future<Uint8List> getFile(ChatMessage message, String fileId) =>
      guardRequest(() => _remote.getFile('${_message(message)}/files/$fileId/content'));

  @override
  Future<void> react(ChatMessage message, ChatReactionType? type) => guardRequest(() {
    final path = '${_message(message)}/reaction';
    return type == null ? _remote.delete(path) : _remote.put(path, {'type': type.code});
  });

  @override
  Future<List<ChatReactor>> getReactors(ChatMessage message) =>
      guardRequest(() async => chatReactorsFromJson(await _remote.getList('${_message(message)}/reactions')));

  @override
  Future<void> pin(ChatMessage message) => guardRequest(() => _remote.put('${_message(message)}/pin'));

  @override
  Future<void> unpin(String roomId) => guardRequest(() => _remote.delete('${_room(roomId)}/pin'));

  @override
  Future<void> read(String roomId, int seq) => guardRequest(() => _remote.put('${_room(roomId)}/read', {'seq': seq}));

  @override
  Future<void> setMuted(String roomId, {required bool muted}) =>
      guardRequest(() => _remote.put('${_room(roomId)}/muted', {'muted': muted}));

  @override
  Future<void> setViewing(String roomId, {required bool viewing}) => guardRequest(() {
    final path = '${_room(roomId)}/viewing';
    return viewing ? _remote.put(path) : _remote.delete(path);
  });

  @override
  Future<void> report(ChatMessage message, ReportReason reason) =>
      guardRequest(() => _remote.put('${_message(message)}/report', {'reason': reason.code}));

  @override
  Future<void> block(String roomId, String participantId) =>
      guardRequest(() => _remote.put('${_room(roomId)}/participants/$participantId/block'));

  @override
  Future<void> leave(String roomId) => guardRequest(() => _remote.delete('${_room(roomId)}/participants/me'));

  // 방의 id는 주소에서 올 수 있다
  String _room(String id) => '/${Uri.encodeComponent(id)}';

  String _message(ChatMessage message) => '${_room(message.roomId)}/messages/${message.id}';
}
