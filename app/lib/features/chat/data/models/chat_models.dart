import '../../../auth/domain/entities/avatar.dart';
import '../../../game/data/models/game_models.dart' show sharedGameFromJson;
import '../../../quiz/data/models/quiz_models.dart' show sharedQuizFromJson;
import '../../domain/entities/chat.dart';

/// 서버의 ChatMessageResponse. API와 실시간 채널이 함께 쓴다.
ChatMessage chatMessageFromJson(Map<String, dynamic> json) => ChatMessage(
  roomId: json['roomId'] as String,
  id: json['id'] as String,
  seq: json['seq'] as int,
  // 관리자가 숨긴 것(HIDDEN)과 새로 생긴 종류는 안내로 보인다
  type: ChatMessageType.values.firstWhere(
    (type) => type.name.toUpperCase() == json['type'],
    orElse: () => ChatMessageType.notice,
  ),
  senderId: json['senderId'] as String?,
  sender: json['sender'] as String? ?? '',
  avatar: faceOf(json['avatar'], json['photoUrl']),
  content: json['content'] as String,
  // 문서를 보내기 전 버전의 서버는 주지 않는다
  text: json['text'] as String? ?? json['content'] as String,
  photos: [
    for (final file in (json['files'] as List).cast<Map<String, dynamic>>())
      ChatPhoto(
        id: file['id'] as String,
        name: file['originalName'] as String,
        contentType: file['contentType'] as String,
      ),
  ],
  documents: [
    for (final file in (json['documents'] as List? ?? const []).cast<Map<String, dynamic>>())
      ChatDocument(
        id: file['id'] as String,
        name: file['originalName'] as String,
        contentType: file['contentType'] as String,
        sizeBytes: file['sizeBytes'] as int,
      ),
  ],
  clientMessageId: json['clientMessageId'] as String?,
  createdAt: DateTime.parse(json['createdAt'] as String),
  reply: switch (json['reply']) {
    final Map<String, dynamic> reply => ChatReply(
      id: reply['id'] as String?,
      seq: reply['seq'] as int?,
      senderId: reply['senderId'] as String?,
      sender: reply['sender'] as String?,
      content: reply['content'] as String?,
    ),
    _ => null,
  },
  story: switch (json['story']) {
    final Map<String, dynamic> story => (
      id: story['id'] as String?,
      memberId: story['memberId'] as String?,
      photo: story['photoPath'] as String?,
    ),
    _ => null,
  },
  emoticon: switch (json['emoticon']) {
    final Map<String, dynamic> emoticon => (
      id: emoticon['id'] as String,
      packId: emoticon['packId'] as String?,
      name: emoticon['name'] as String?,
      url: emoticon['url'] as String?,
    ),
    _ => null,
  },
  game: sharedGameFromJson(json['game']),
  quiz: sharedQuizFromJson(json['quiz']),
  shared: _sharedFromJson(json['shared']),
  reactions: _reactionsFromJson(json),
);

/// 서버의 ChatSharedResponse. 이 버전의 앱이 모르는 종류면 null이고 글로 보인다.
ChatShared? _sharedFromJson(Object? json) => switch (json) {
  final Map<String, dynamic> it when const {'FEED_POST', 'STORY'}.contains(it['type']) => ChatShared(
    isStory: it['type'] == 'STORY',
    id: it['id'] as String?,
    memberId: it['memberId'] as String?,
    name: it['name'] as String?,
    avatar: faceOf(it['avatar'], it['photoUrl']),
    isOfficial: it['official'] as bool,
    logoUrl: it['logoUrl'] as String?,
    photo: it['photoPath'] as String?,
    content: it['content'] as String?,
  ),
  _ => null,
};

/// 서버의 ChatRoomResponse.
ChatRoom chatRoomFromJson(Map<String, dynamic> json) => ChatRoom(
  id: json['id'] as String,
  kind: json['kind'] as String,
  targetId: json['targetId'] as String,
  title: json['title'] as String,
  peer: json['peer'] as String?,
  peerAvatar: faceOf(json['peerAvatar'], json['peerPhotoUrl']),
  peerMemberId: json['peerMemberId'] as String?,
  avatars: [
    for (final (index, avatar) in (json['avatars'] as List).indexed)
      faceOf(avatar, (json['photoUrls'] as List?)?.elementAtOrNull(index)),
  ],
  label: json['label'] as String?,
  memberCount: json['memberCount'] as int,
  myParticipantId: json['myParticipantId'] as String,
  muted: json['muted'] as bool,
  unreadCount: json['unreadCount'] as int,
  closed: json['closed'] as bool,
  lastMessage: switch (json['lastMessage']) {
    final Map<String, dynamic> message => chatMessageFromJson(message),
    _ => null,
  },
);

/// 서버의 ChatRoomDetailResponse.
ChatRoomDetail chatRoomDetailFromJson(Map<String, dynamic> json) => (
  room: chatRoomFromJson(json['room'] as Map<String, dynamic>),
  participants: [
    for (final row in (json['participants'] as List).cast<Map<String, dynamic>>())
      ChatParticipant(
        id: row['id'] as String,
        name: row['name'] as String,
        avatar: faceOf(row['avatar'], row['photoUrl']),
        blocked: row['blocked'] as bool,
        lastReadSeq: row['lastReadSeq'] as int,
        badge: row['badge'] as String?,
      ),
  ],
  pin: switch (json['pin']) {
    final Map<String, dynamic> pin => (
      message: chatMessageFromJson(pin['message'] as Map<String, dynamic>),
      by: pin['pinnedBy'] as String? ?? '',
    ),
    _ => null,
  },
);

/// 서버의 ChatReadResponse.
ChatRead chatReadFromJson(Map<String, dynamic> json) =>
    (roomId: json['roomId'] as String, participantId: json['participantId'] as String, seq: json['seq'] as int);

/// 서버의 ChatReactionEventResponse.
ChatReactionChange chatReactionChangeFromJson(Map<String, dynamic> json) => (
  roomId: json['roomId'] as String,
  messageId: json['messageId'] as String,
  version: json['version'] as int,
  reactions: _reactionsFromJson(json),
);

/// 서버의 ChatReactorResponse. 모르는 종류의 공감은 뺀다.
List<ChatReactor> chatReactorsFromJson(List<dynamic> json) => [
  for (final row in json.cast<Map<String, dynamic>>())
    if (ChatReactionType.of(row['type']) case final type?)
      (
        participantId: row['participantId'] as String,
        name: row['name'] as String,
        avatar: faceOf(row['avatar'], row['photoUrl']),
        type: type,
      ),
];

// 공감이 생기기 전 버전의 서버는 주지 않는다
ChatReactions _reactionsFromJson(Map<String, dynamic> json) => ChatReactions({
  for (final row in (json['reactions'] as List? ?? const []).cast<Map<String, dynamic>>())
    ?ChatReactionType.of(row['type']): row['count'] as int,
}, ChatReactionType.of(json['myReaction']));

/// 서버의 ChatMessagesResponse.
ChatPage chatPageFromJson(Map<String, dynamic> json) => (
  messages: [for (final row in (json['messages'] as List).cast<Map<String, dynamic>>()) chatMessageFromJson(row)],
  hasMore: json['hasMore'] as bool,
);
