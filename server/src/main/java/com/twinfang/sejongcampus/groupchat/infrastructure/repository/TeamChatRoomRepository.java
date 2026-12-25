package com.twinfang.sejongcampus.groupchat.infrastructure.repository;

import com.twinfang.sejongcampus.chat.core.ChatRoomKind;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 팀 채팅방의 이름과 초대 코드. 참여자와 대화는 채팅이 갖는다 */
@Repository
@RequiredArgsConstructor
public class TeamChatRoomRepository {

  private static final String SELECT = "SELECT id, name, invite_code FROM team_chat_room ";

  private final JdbcClient jdbcClient;

  public record TeamChatRoom(UUID id, String name, String inviteCode) {
  }

  /** 내가 있는 팀 채팅방에 지금 함께 있는 학생 */
  public record Teammate(UUID teamId, String teamName, UUID memberId) {
  }

  public UUID create(String name, UUID creatorId, String inviteCode) {
    return jdbcClient.sql("INSERT INTO team_chat_room (name, creator_id, invite_code) VALUES (:name, :creatorId, :inviteCode) RETURNING id")
        .param("name", name).param("creatorId", creatorId).param("inviteCode", inviteCode)
        .query(UUID.class).single();
  }

  public TeamChatRoom find(UUID id) {
    return jdbcClient.sql(SELECT + "WHERE id = :id").param("id", id).query(TeamChatRoom.class).single();
  }

  public Optional<TeamChatRoom> findByCode(String inviteCode) {
    return jdbcClient.sql(SELECT + "WHERE invite_code = :inviteCode").param("inviteCode", inviteCode).query(TeamChatRoom.class).optional();
  }

  /** 들어오는 동안 코드가 바뀌지 않게 잠근다 */
  public Optional<TeamChatRoom> lockByCode(String inviteCode) {
    return jdbcClient.sql(SELECT + "WHERE invite_code = :inviteCode FOR UPDATE").param("inviteCode", inviteCode)
        .query(TeamChatRoom.class).optional();
  }

  /** 방장은 지금 있는 사람 가운데 가장 먼저 들어온 사람이다. 만든 사람이 나가거나 탈퇴하면 다음 사람이 저절로 이어받는다 */
  public Optional<UUID> findLeaderId(UUID id) {
    return jdbcClient.sql("""
            SELECT p.member_id FROM chat_room r JOIN chat_participant p ON p.room_id = r.id AND p.left_at IS NULL
            WHERE r.kind = :kind AND r.target_id = :id ORDER BY p.joined_seq, p.created_at, p.id LIMIT 1""")
        .param("kind", ChatRoomKind.TEAM_GROUP.name()).param("id", id)
        .query(UUID.class).optional();
  }

  public List<Teammate> findTeammates(UUID memberId) {
    return jdbcClient.sql("""
            SELECT t.id AS team_id, t.name AS team_name, p.member_id
            FROM chat_participant me JOIN chat_room r ON r.id = me.room_id AND r.kind = :kind
            JOIN team_chat_room t ON t.id = r.target_id
            JOIN chat_participant p ON p.room_id = r.id AND p.id <> me.id AND p.left_at IS NULL AND p.member_id IS NOT NULL
            WHERE me.member_id = :memberId AND me.left_at IS NULL
            ORDER BY t.created_at DESC, t.id""")
        .param("kind", ChatRoomKind.TEAM_GROUP.name()).param("memberId", memberId)
        .query(Teammate.class).list();
  }

  public void changeCode(UUID id, String inviteCode) {
    jdbcClient.sql("UPDATE team_chat_room SET invite_code = :inviteCode, code_changed_at = now() WHERE id = :id")
        .param("inviteCode", inviteCode).param("id", id)
        .update();
  }
}
