package com.twinfang.sejongcampus.club.infrastructure.repository;

import static com.twinfang.sejongcampus.club.infrastructure.repository.ClubLeaderRepository.CLUBS;
import static com.twinfang.sejongcampus.club.infrastructure.repository.ClubLeaderRepository.POSITIONS;
import static com.twinfang.sejongcampus.club.infrastructure.repository.ClubLeaderRepository.REACHED;

import com.twinfang.sejongcampus.chat.core.ChatRoomKind;
import com.twinfang.sejongcampus.club.application.dto.request.ClubAudienceRequest;
import com.twinfang.sejongcampus.club.application.dto.response.AdminClubLeaderRoomResponse;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 세종캠퍼스와 회장단의 채팅방. 이름, 참여자와 대화는 채팅이 갖는다 */
@Repository
@RequiredArgsConstructor
public class ClubLeaderRoomRepository {

  private static final String JOIN_CHAT = "JOIN chat_room r ON r.kind = '" + ChatRoomKind.CLUB_LEADER_GROUP + "' AND r.target_id = t.id ";
  private static final String UNREAD = """
      (SELECT count(*) FROM chat_message s
        WHERE s.room_id = r.id AND s.seq > t.admin_read_seq AND s.type = 'MESSAGE' AND s.admin_name IS NULL AND NOT s.hidden)
      """;
  private static final String SELECT = """
      SELECT t.id, r.id AS chat_room_id, r.title, t.president_only, r.closed_at IS NOT NULL AS closed, r.last_message_at, %s,
        (SELECT count(*) FROM chat_participant p WHERE p.room_id = r.id AND p.left_at IS NULL) AS member_count, %s AS unread_count
      FROM club_leader_room t %s
      """.formatted(CLUBS, UNREAD, JOIN_CHAT);

  private final JdbcClient jdbcClient;

  public UUID create(ClubAudienceRequest audience) {
    return jdbcClient.sql("INSERT INTO club_leader_room (president_only, club_ids) VALUES (:presidentOnly, CAST(:clubIds AS uuid[])) RETURNING id")
        .param("presidentOnly", audience.presidentOnly()).param("clubIds", ClubLeaderRepository.toArray(audience.clubIds()))
        .query(UUID.class).single();
  }

  public List<AdminClubLeaderRoomResponse> findAll() {
    return find("", Map.of());
  }

  public Optional<AdminClubLeaderRoomResponse> find(UUID id) {
    return find("WHERE t.id = :id ", Map.of("id", id)).stream().findFirst();
  }

  /** 이 동아리의 회장단이 들어 있을 수 있는 방. 여러 방을 차례로 잠가도 엇갈리지 않게 늘 같은 순서로 준다 */
  public List<UUID> findIds(UUID clubId) {
    return jdbcClient.sql("SELECT id FROM club_leader_room WHERE club_ids IS NULL OR :clubId = ANY (club_ids) ORDER BY id")
        .param("clubId", clubId)
        .query(UUID.class).list();
  }

  /** 지금 방에 있어야 할 회장단 */
  public Set<UUID> findMemberIds(UUID id) {
    return jdbcClient.sql("SELECT DISTINCT l.member_id FROM club_leader_room t JOIN club_leader l ON " + REACHED + " WHERE t.id = :id")
        .param("id", id)
        .query(UUID.class).set();
  }

  /** 회원마다 맡은 동아리와 권한. 이 방의 회장단이 아닌 회원은 빠진다 */
  public Map<UUID, String> findPositions(UUID id) {
    return jdbcClient.sql("SELECT l.member_id, " + POSITIONS + " AS positions FROM club_leader_room t JOIN club_leader l ON " + REACHED
            + " JOIN club c ON c.id = l.club_id WHERE t.id = :id GROUP BY l.member_id")
        .param("id", id)
        .query((rs, row) -> Map.entry(rs.getObject("member_id", UUID.class), rs.getString("positions")))
        .list().stream().collect(Collectors.toMap(Map.Entry::getKey, Map.Entry::getValue));
  }

  public Set<UUID> findExisting(Collection<UUID> ids) {
    return jdbcClient.sql("SELECT id FROM club_leader_room WHERE id IN (:ids)").param("ids", ids).query(UUID.class).set();
  }

  /** 여러 관리자의 요청이 늦게 와도 읽은 위치는 뒤로 가지 않는다 */
  public void read(UUID id, long seq) {
    jdbcClient.sql("UPDATE club_leader_room SET admin_read_seq = greatest(admin_read_seq, :seq) WHERE id = :id").param("seq", seq).param("id", id).update();
  }

  public long countUnread() {
    return jdbcClient.sql("SELECT coalesce(sum(" + UNREAD + "), 0) FROM club_leader_room t " + JOIN_CHAT).query(Long.class).single();
  }

  private List<AdminClubLeaderRoomResponse> find(String where, Map<String, UUID> params) {
    return jdbcClient.sql(SELECT + where + "ORDER BY r.last_message_at DESC, t.id")
        .params(params)
        .query((rs, row) -> new AdminClubLeaderRoomResponse(rs.getObject("id", UUID.class), rs.getObject("chat_room_id", UUID.class), rs.getString("title"),
            rs.getBoolean("president_only"), ClubLeaderRepository.toClubs(rs), rs.getInt("member_count"), rs.getInt("unread_count"), rs.getBoolean("closed"),
            rs.getTimestamp("last_message_at").toInstant()))
        .list();
  }
}
