package com.twinfang.sejongcampus.club.infrastructure.repository;

import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 동아리가 만든 채팅방의 이름. 참여자와 대화는 채팅이 갖는다 */
@Repository
@RequiredArgsConstructor
public class ClubChatRoomRepository {

  private final JdbcClient jdbcClient;

  public record ClubChatRoom(UUID id, String name) {
  }

  public UUID create(UUID clubId, String name) {
    return jdbcClient.sql("INSERT INTO club_chat_room (club_id, name) VALUES (:clubId, :name) RETURNING id")
        .param("clubId", clubId).param("name", name)
        .query(UUID.class).single();
  }

  public List<ClubChatRoom> findAll(UUID clubId) {
    return jdbcClient.sql("SELECT id, name FROM club_chat_room WHERE club_id = :clubId AND deleted_at IS NULL ORDER BY created_at, id")
        .param("clubId", clubId)
        .query(ClubChatRoom.class).list();
  }

  public Optional<ClubChatRoom> find(UUID clubId, UUID id) {
    return jdbcClient.sql("SELECT id, name FROM club_chat_room WHERE id = :id AND club_id = :clubId AND deleted_at IS NULL")
        .param("id", id).param("clubId", clubId)
        .query(ClubChatRoom.class).optional();
  }

  public void rename(UUID id, String name) {
    jdbcClient.sql("UPDATE club_chat_room SET name = :name WHERE id = :id").param("name", name).param("id", id).update();
  }

  public void delete(UUID id) {
    jdbcClient.sql("UPDATE club_chat_room SET deleted_at = now() WHERE id = :id").param("id", id).update();
  }

  /** 없앤 방도 찾는다 */
  public Map<UUID, String> findClubNames(Collection<UUID> ids) {
    return jdbcClient.sql("SELECT r.id, c.name FROM club_chat_room r JOIN club c ON c.id = r.club_id WHERE r.id IN (:ids)")
        .param("ids", ids)
        .query(ClubChatRoom.class).list().stream()
        .collect(Collectors.toMap(ClubChatRoom::id, ClubChatRoom::name));
  }

  public List<UUID> findManagerIds(UUID id) {
    return jdbcClient.sql("SELECT m.member_id FROM club_chat_room r JOIN club_manager m ON m.club_id = r.club_id WHERE r.id = :id")
        .param("id", id)
        .query(UUID.class).list();
  }
}
