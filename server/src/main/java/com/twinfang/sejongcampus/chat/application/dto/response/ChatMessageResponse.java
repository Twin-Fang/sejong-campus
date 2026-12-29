package com.twinfang.sejongcampus.chat.application.dto.response;

import com.twinfang.sejongcampus.chat.core.ChatMessageType;
import com.twinfang.sejongcampus.chat.core.ChatReactionType;
import com.twinfang.sejongcampus.emoticon.application.dto.response.SentEmoticonResponse;
import com.twinfang.sejongcampus.file.application.dto.response.FileResponse;
import com.twinfang.sejongcampus.member.core.Avatar;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import java.util.stream.Stream;

/**
 * API와 실시간 채널이 함께 쓰는 메시지. senderId는 회원이 아니라 이 방의 참여자 id이고, 보낸 학생이 탈퇴했거나 NOTICE면 null이다.
 * avatar는 익명으로 들어온 사람이면 null이다. HIDDEN이면 content는 안내이고 files와 documents는 비어 있다.
 * 앱은 모르는 type을 content만 적은 안내로 보이므로 HIDDEN을 모르는 앱에서도 빈 말풍선이 되지 않는다.
 * files는 사진만, documents는 문서만 담는다. documents를 모르는 앱에서도 무엇이 왔는지 보이게 content에는 문서 이름을 덧붙이고,
 * 보낸 그대로의 글은 text에 둔다. documents를 그리는 화면은 content 대신 text를 쓴다.
 * reply는 답장한 메시지이고 답장이 아니면 null이다. story는 스토리에 한 답장이 아니면 null이다.
 * emoticon은 이모티콘 메시지가 아니면 null이다. 이모티콘이면 content는 "이모티콘"이고 text는 비어 있다.
 * game은 미니게임의 방이나 결과를 보낸 메시지가 아니면 null이고, 이 값을 모르는 화면은 content를 보인다.
 * quiz는 퀴즈 방이나 결과를 보낸 메시지가 아니면 null이고, 이 값을 모르는 화면은 content를 보인다.
 * shared는 피드의 글이나 스토리를 보낸 메시지가 아니면 null이다. content와 text는 "게시물을 보냈어요" 같은 안내라서, shared를 그리는 화면은 둘 다 쓰지 않는다.
 * reactions는 종류마다의 공감 수이고 아무도 하지 않은 종류는 빠진다. myReaction은 내가 한 공감이고 없으면 null이다.
 * official이면 세종캠퍼스가 보낸 것이고 senderId와 avatar는 null이다
 */
public record ChatMessageResponse(UUID roomId, UUID id, long seq, ChatMessageType type, UUID senderId, String sender,
    Avatar avatar, String photoUrl, String content, String text, List<FileResponse> files, List<FileResponse> documents, UUID clientMessageId, Instant createdAt,
    ChatReplyResponse reply, ChatStoryResponse story, boolean official, SentEmoticonResponse emoticon, ChatGameResponse game, ChatQuizResponse quiz,
    ChatShareResponse shared, List<ChatReactionCountResponse> reactions, ChatReactionType myReaction) {

  public ChatMessageResponse withAttachments(List<FileResponse> attachments) {
    List<FileResponse> documents = attachments.stream().filter(file -> !file.fileType().isImage()).toList();
    String content = emoticon != null ? this.content : String.join("\n", Stream.concat(Stream.of(text).filter(it -> !it.isEmpty()),
        documents.stream().map(document -> "파일: " + document.originalName())).toList());
    return new ChatMessageResponse(roomId, id, seq, type, senderId, sender, avatar, photoUrl, content, text,
        attachments.stream().filter(file -> file.fileType().isImage()).toList(), documents, clientMessageId, createdAt, reply, story, official, emoticon, game, quiz, shared,
        reactions, myReaction);
  }

  public ChatMessageResponse withReferences(ChatReplyResponse reply, ChatStoryResponse story, ChatShareResponse shared) {
    return new ChatMessageResponse(roomId, id, seq, type, senderId, sender, avatar, photoUrl, content, text, files, documents, clientMessageId, createdAt, reply, story, official, emoticon, game, quiz, shared,
        reactions, myReaction);
  }

  public ChatMessageResponse withEmoticon(SentEmoticonResponse emoticon) {
    return new ChatMessageResponse(roomId, id, seq, type, senderId, sender, avatar, photoUrl, content, text, files, documents, clientMessageId, createdAt, reply, story, official, emoticon, game, quiz, shared,
        reactions, myReaction);
  }

  public ChatMessageResponse withReactions(List<ChatReactionCountResponse> reactions, ChatReactionType myReaction) {
    return new ChatMessageResponse(roomId, id, seq, type, senderId, sender, avatar, photoUrl, content, text, files, documents, clientMessageId, createdAt, reply, story, official, emoticon, game, quiz, shared,
        reactions, myReaction);
  }
}
