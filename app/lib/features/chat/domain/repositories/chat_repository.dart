import 'dart:typed_data';

import '../../../community/domain/entities/moderation.dart';
import '../entities/chat.dart';

/// 채팅. 방은 장터나 동아리 같은 서비스가 만들고, 여기서는 만들어진 방을 다룬다. 실패하면 AppException을 던진다.
abstract interface class ChatRepository {
  /// 그 서비스의 방. [domain]이 null이면 모든 방이다. 마지막 메시지가 최근인 방부터.
  Future<List<ChatRoom>> getRooms(ChatDomain? domain);

  /// 알림을 끈 방을 뺀, 읽지 않은 메시지가 있는지.
  Future<bool> hasUnread();

  Future<ChatRoomDetail> getRoom(String roomId);

  /// [afterSeq]의 다음부터, 또는 [beforeSeq]의 바로 앞까지. 둘 다 없으면 가장 최근 것이다.
  Future<ChatPage> getMessages(String roomId, {int? beforeSeq, int? afterSeq, int? size});

  /// 같은 [OutgoingMessage.clientMessageId]로 다시 보내도 한 번만 저장된다.
  Future<ChatMessage> send(String roomId, OutgoingMessage message);

  /// 먼저 올리고 보낼 때 id로 붙인다.
  Future<String> uploadPhoto(PickedFile photo);

  Future<String> uploadDocument(PickedFile document);

  /// 메시지의 사진이나 문서.
  Future<Uint8List> getFile(ChatMessage message, String fileId);

  /// 공감한다. 다른 공감을 했으면 바뀌고, [type]이 null이면 거둔다.
  Future<void> react(ChatMessage message, ChatReactionType? type);

  /// 공감한 사람. 먼저 한 사람부터.
  Future<List<ChatReactor>> getReactors(ChatMessage message);

  /// 방의 공지로 고정한다. 앞의 공지는 내려간다.
  Future<void> pin(ChatMessage message);

  Future<void> unpin(String roomId);

  Future<void> read(String roomId, int seq);

  Future<void> setMuted(String roomId, {required bool muted});

  /// 방을 보고 있으면 서버가 푸시를 보내지 않는다. 보는 동안 20초마다 알린다.
  Future<void> setViewing(String roomId, {required bool viewing});

  Future<void> report(ChatMessage message, ReportReason reason);

  Future<void> block(String roomId, String participantId);

  Future<void> leave(String roomId);
}
