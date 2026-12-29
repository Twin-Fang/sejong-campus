import 'dart:typed_data';

import '../../../auth/domain/entities/avatar.dart';
import '../../../emoticon/domain/entities/emoticon.dart';
import '../../../game/domain/entities/game.dart';
import '../../../quiz/domain/entities/quiz.dart' show SharedQuiz;

/// 서버의 ChatMessageType. joined와 left는 들어오고 나간 안내, notice는 방이 딸린 서비스가 남긴 안내다.
enum ChatMessageType { message, joined, left, notice }

/// 메시지에 다는 공감. 차례는 서버와 고르는 줄이 같다.
enum ChatReactionType {
  heart('HEART'),
  thumbsUp('THUMBS_UP'),
  check('CHECK'),
  laugh('LAUGH'),
  surprised('SURPRISED'),
  sad('SAD');

  const ChatReactionType(this.code);

  /// 이 버전의 앱이 모르는 종류면 null이다.
  static ChatReactionType? of(Object? code) => values.where((type) => type.code == code).firstOrNull;

  final String code;
}

/// 메시지에 달린 공감. 아무도 하지 않은 종류는 없고, 내가 하지 않았으면 [mine]이 null이다.
class ChatReactions {
  const ChatReactions(this.counts, this.mine);

  static const none = ChatReactions({}, null);

  final Map<ChatReactionType, int> counts;
  final ChatReactionType? mine;

  /// 내 공감을 [type]으로 바꾼 것. null이면 거둔다.
  ChatReactions react(ChatReactionType? type) => ChatReactions({
    for (final it in ChatReactionType.values)
      if ((counts[it] ?? 0) - (it == mine ? 1 : 0) + (it == type ? 1 : 0) case final count when count > 0) it: count,
  }, type);
}

/// 실시간으로 온 공감. 그 메시지의 공감 전부이고, 순서가 바뀌어 올 수 있어 [version]이 큰 것만 따른다.
typedef ChatReactionChange = ({String roomId, String messageId, int version, ChatReactions reactions});

/// 공감한 사람.
typedef ChatReactor = ({String participantId, String name, ProfileFace avatar, ChatReactionType type});

/// 채팅 목록을 나누는 서비스. 이름은 서버의 ChatDomain과 같다.
enum ChatDomain { market, club, friend, course, team, gather, support }

class ChatPhoto {
  const ChatPhoto({required this.id, required this.name, required this.contentType});

  final String id;
  final String name;
  final String contentType;
}

class ChatDocument {
  const ChatDocument({required this.id, required this.name, required this.contentType, required this.sizeBytes});

  final String id;
  final String name;
  final String contentType;
  final int sizeBytes;
}

/// 답장한 메시지. 숨겼거나 들어오기 전의 것처럼 볼 수 없으면 모든 값이 null이다.
class ChatReply {
  const ChatReply({this.id, this.seq, this.senderId, this.sender, this.content});

  /// 이 메시지에 답장할 때 위에 보일 것. 서버가 주는 것과 같다.
  ChatReply.of(ChatMessage message)
    : this(
        id: message.id,
        seq: message.seq,
        senderId: message.senderId,
        sender: message.sender,
        content: message.text.isNotEmpty
            ? message.text
            : message.emoticon != null
            ? message.content
            : message.photos.isNotEmpty
            ? '사진'
            : message.documents.firstOrNull?.name ?? '',
      );

  final String? id;
  final int? seq;
  final String? senderId;
  final String? sender;
  final String? content;
}

/// 답장한 스토리. 사라졌거나 지금 볼 수 없으면 모든 값이 null이다. [photo]는 사진을 받을 주소다.
typedef ChatStory = ({String? id, String? memberId, String? photo});

/// 메시지로 온 이모티콘. 막은 묶음이면 [packId]와 [name], [url]이 null이다.
typedef SentEmoticon = ({String id, String? packId, String? name, String? url});

/// 채팅으로 보낸 피드의 글이나 스토리. 지웠거나 볼 수 없으면 [isStory] 말고는 비어 있다. [photo]는 사진을 받을 주소다.
class ChatShared {
  const ChatShared({
    required this.isStory,
    required this.avatar,
    required this.isOfficial,
    this.id,
    this.memberId,
    this.name,
    this.logoUrl,
    this.photo,
    this.content,
  });

  final bool isStory;
  final String? id;

  /// 단체가 올렸으면([isOfficial]) 공식 계정의 id다.
  final String? memberId;
  final String? name;
  final ProfileFace avatar;
  final bool isOfficial;
  final String? logoUrl;
  final String? photo;
  final String? content;
}

class ChatMessage {
  const ChatMessage({
    required this.roomId,
    required this.id,
    required this.seq,
    required this.type,
    required this.sender,
    required this.avatar,
    required this.content,
    required this.text,
    required this.photos,
    required this.documents,
    required this.createdAt,
    this.senderId,
    this.clientMessageId,
    this.reply,
    this.story,
    this.emoticon,
    this.game,
    this.quiz,
    this.shared,
    this.reactions = ChatReactions.none,
  });

  final String roomId;
  final String id;

  /// 방 안의 차례. 받는 순서는 바뀔 수 있어 이것으로 줄을 세운다. 차단한 사람의 번호는 비어 있다.
  final int seq;
  final ChatMessageType type;

  /// 회원이 아니라 이 방의 참여자 id다. 탈퇴했거나 안내면 null이다.
  final String? senderId;
  final String sender;
  final ProfileFace avatar;

  /// 목록과 안내에 적는 글. 문서를 보냈으면 그 이름이 들어 있다.
  final String content;

  /// 보낸 그대로의 글. 말풍선에는 이것을 적고 문서는 따로 그린다.
  final String text;
  final List<ChatPhoto> photos;
  final List<ChatDocument> documents;

  /// 보낸 기기가 메시지마다 만든 값. 보내는 중이던 것과 같은 메시지인지 안다.
  final String? clientMessageId;
  final DateTime createdAt;

  /// 답장이 아니면 null이다.
  final ChatReply? reply;

  /// 스토리에 한 답장이 아니면 null이다.
  final ChatStory? story;

  /// 이모티콘 메시지가 아니면 null이다. 이모티콘이면 [content]는 "이모티콘"이고 [text]는 비어 있다.
  final SentEmoticon? emoticon;

  /// 미니게임의 방이나 결과가 아니면 null이다. [text]에는 같은 내용이 글로 있다.
  final SharedGame? game;

  /// 퀴즈의 방이나 결과가 아니면 null이다. [text]에는 같은 내용이 글로 있다.
  final SharedQuiz? quiz;

  /// 피드의 글이나 스토리를 보낸 것이 아니면 null이다. 있으면 [text]는 "게시물을 보냈어요" 같은 안내라 카드만 그린다.
  final ChatShared? shared;

  /// 받았을 때의 공감. 그 뒤에 바뀐 것은 방의 상태에 있다.
  final ChatReactions reactions;

  bool get isNote => type != ChatMessageType.message;
}

class ChatRoom {
  const ChatRoom({
    required this.id,
    required this.kind,
    required this.targetId,
    required this.title,
    required this.peerAvatar,
    required this.avatars,
    required this.memberCount,
    required this.myParticipantId,
    required this.muted,
    required this.unreadCount,
    required this.closed,
    this.peer,
    this.peerMemberId,
    this.label,
    this.lastMessage,
  });

  final String id;

  /// 방이 딸린 서비스와 그 글. 채팅은 뜻을 모르고 서비스가 읽는다.
  final String kind;
  final String targetId;
  final String title;

  /// 1:1 방의 상대. 단체 방이면 null이다.
  final String? peer;
  final ProfileFace peerAvatar;

  /// 프로필을 열 회원 id. 상대가 이름을 모두 보인 방에서만 온다.
  final String? peerMemberId;

  /// 단체 방에 있는 다른 사람. 두 명까지다.
  final List<ProfileFace> avatars;

  /// 장터 글의 종류나 동아리 이름. 글을 지웠으면 null이다.
  final String? label;
  final int memberCount;
  final String myParticipantId;
  final bool muted;

  /// 100까지만 센다.
  final int unreadCount;
  final ChatMessage? lastMessage;

  /// 더 보낼 수 없고 지난 대화는 볼 수 있다.
  final bool closed;

  bool get isGroup => peer == null;

  /// 세종캠퍼스와 이야기하는 방. 이름표가 "세종캠퍼스"다.
  bool get isOfficial => kind == 'CLUB_LEADER_GROUP';

  /// 이 버전의 앱이 모르는 종류면 null이다.
  ChatDomain? get domain => ChatDomain.values.asNameMap()[kind.split('_').first.toLowerCase()];
}

class ChatParticipant {
  const ChatParticipant({
    required this.id,
    required this.name,
    required this.avatar,
    required this.blocked,
    required this.lastReadSeq,
    this.badge,
  });

  final String id;
  final String name;
  final ProfileFace avatar;

  /// 내가 차단했다.
  final bool blocked;

  /// 여기까지 읽었다. 들어오기 전의 메시지는 읽은 것으로 친다.
  final int lastReadSeq;

  /// 단체 방의 글쓴이나 운영진 표시.
  final String? badge;

  /// 늦게 온 이전 위치로는 돌아가지 않는다.
  ChatParticipant readUpTo(int seq) => seq <= lastReadSeq
      ? this
      : ChatParticipant(id: id, name: name, avatar: avatar, blocked: blocked, lastReadSeq: seq, badge: badge);
}

/// 실시간으로 온 읽음. 이 참여자가 [seq]까지 읽었다.
typedef ChatRead = ({String roomId, String participantId, int seq});

/// 방에 고정한 공지. [by]는 고정한 사람의 이름이다.
typedef ChatPin = ({ChatMessage message, String by});

typedef ChatRoomDetail = ({ChatRoom room, List<ChatParticipant> participants, ChatPin? pin});

/// 번호가 작은 것부터다.
typedef ChatPage = ({List<ChatMessage> messages, bool hasMore});

/// 보내려고 고른 사진이나 문서.
typedef PickedFile = ({String name, Uint8List bytes});

/// 보내는 중이거나 보내지 못한 내 메시지.
class OutgoingMessage {
  const OutgoingMessage({
    required this.clientMessageId,
    required this.content,
    this.photos = const [],
    this.documents = const [],
    this.uploadedIds = const [],
    this.reply,
    this.emoticon,
    this.failed = false,
  });

  final String clientMessageId;
  final String content;
  final List<PickedFile> photos;
  final List<PickedFile> documents;

  /// 이미 올린 것. 사진, 문서 차례다. 다시 보낼 때 또 올리지 않는다.
  final List<String> uploadedIds;

  /// 답장할 메시지.
  final ChatReply? reply;

  /// 있으면 글과 파일이 없다.
  final Emoticon? emoticon;
  final bool failed;

  OutgoingMessage copyWith({List<String>? uploadedIds, bool? failed}) => OutgoingMessage(
    clientMessageId: clientMessageId,
    content: content,
    photos: photos,
    documents: documents,
    uploadedIds: uploadedIds ?? this.uploadedIds,
    reply: reply,
    emoticon: emoticon,
    failed: failed ?? this.failed,
  );
}
