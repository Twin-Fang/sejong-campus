package com.twinfang.sejongcampus.club.infrastructure.repository;

import com.twinfang.sejongcampus.club.application.dto.request.ClubPollRequest;
import com.twinfang.sejongcampus.club.infrastructure.repository.ClubMemberRepository.PersonState;
import com.twinfang.sejongcampus.member.core.Avatar;
import java.sql.Timestamp;
import java.sql.Types;
import java.time.Instant;
import java.time.LocalDate;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import java.util.stream.IntStream;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 투표와 보기, 고른 것. 익명 투표에서 누가 무엇을 골랐는지는 본인의 것 말고는 꺼내지 않는다 */
@Repository
@RequiredArgsConstructor
public class ClubPollRepository {

  // now()는 트랜잭션을 시작한 때라서, 잠금을 기다리는 사이에 끝난 투표를 열려 있다고 본다
  private static final String CLOSED = "COALESCE(l.closes_at <= clock_timestamp(), FALSE)";
  private static final String SELECT = """
      SELECT l.id, l.question, l.multiple, l.anonymous, l.closes_at, %s AS closed, l.reminded_on, l.created_at,
        (SELECT count(DISTINCT v.member_id) FROM club_poll_option o JOIN club_poll_vote v ON v.option_id = o.id
          JOIN club_person p ON p.member_id = v.member_id WHERE o.poll_id = l.id AND p.club_id = :clubId) AS answered
      FROM club_poll l WHERE l.club_id = :clubId
      """.formatted(CLOSED);

  private final JdbcClient jdbcClient;

  public record PollRow(UUID id, String question, boolean multiple, boolean anonymous, Instant closesAt, boolean closed, LocalDate remindedOn,
      Instant createdAt, int answered) {
  }

  public record OptionRow(UUID id, UUID pollId, String content, boolean mine, int count) {
  }

  public record VoterRow(UUID optionId, String studentId, String major, String name, Avatar avatar, String photoUrl) {
  }

  /** 진행 중인 투표가 앞이고, 그 안에서는 새 투표가 앞이다 */
  public List<PollRow> findAll(UUID clubId, int limit, long offset) {
    return jdbcClient.sql(SELECT + "ORDER BY closed, l.created_at DESC, l.id LIMIT :limit OFFSET :offset")
        .param("clubId", clubId).param("limit", limit).param("offset", offset)
        .query(PollRow.class).list();
  }

  public List<PollRow> findOpen(UUID clubId, int limit) {
    return jdbcClient.sql(SELECT + "AND NOT " + CLOSED + " ORDER BY l.created_at DESC, l.id LIMIT :limit")
        .param("clubId", clubId).param("limit", limit)
        .query(PollRow.class).list();
  }

  public long count(UUID clubId) {
    return jdbcClient.sql("SELECT count(*) FROM club_poll WHERE club_id = :clubId").param("clubId", clubId).query(Long.class).single();
  }

  public Optional<PollRow> find(UUID clubId, UUID id) {
    return jdbcClient.sql(SELECT + "AND l.id = :id").param("clubId", clubId).param("id", id).query(PollRow.class).optional();
  }

  /** memberId는 관리자가 보면 null이다 */
  public List<OptionRow> findOptions(UUID clubId, Collection<UUID> pollIds, UUID memberId) {
    return jdbcClient.sql("""
            SELECT o.id, o.poll_id, o.content,
              EXISTS (SELECT 1 FROM club_poll_vote v WHERE v.option_id = o.id AND v.member_id = CAST(:memberId AS uuid)) AS mine,
              (SELECT count(*) FROM club_poll_vote v JOIN club_person p ON p.member_id = v.member_id
                WHERE v.option_id = o.id AND p.club_id = :clubId) AS count
            FROM club_poll_option o WHERE o.poll_id IN (:pollIds) ORDER BY o.poll_id, o.position""")
        .param("memberId", memberId).param("clubId", clubId).param("pollIds", pollIds)
        .query(OptionRow.class).list();
  }

  /** 익명 투표면 아무도 주지 않는다 */
  public List<VoterRow> findVoters(UUID clubId, UUID id) {
    return jdbcClient.sql("""
            SELECT v.option_id, b.student_id, b.major, b.name, b.avatar, b.photo_url
            FROM club_poll l JOIN club_poll_option o ON o.poll_id = l.id JOIN club_poll_vote v ON v.option_id = o.id
            JOIN club_person p ON p.club_id = l.club_id AND p.member_id = v.member_id JOIN member b ON b.id = v.member_id
            WHERE l.id = :id AND l.club_id = :clubId AND NOT l.anonymous ORDER BY b.student_id""")
        .param("id", id).param("clubId", clubId)
        .query(VoterRow.class).list();
  }

  /** done은 답했는지다. 무엇을 골랐는지는 주지 않는다 */
  public List<PersonState> findPeople(UUID clubId, UUID id) {
    return jdbcClient.sql("""
            SELECT b.id AS member_id, b.student_id, b.major, b.name, b.avatar, b.photo_url,
              EXISTS (SELECT 1 FROM club_poll_vote v JOIN club_poll_option o ON o.id = v.option_id
                WHERE o.poll_id = :id AND v.member_id = b.id) AS done
            FROM club_person p JOIN member b ON b.id = p.member_id WHERE p.club_id = :clubId ORDER BY b.student_id""")
        .param("id", id).param("clubId", clubId)
        .query(PersonState.class).list();
  }

  public UUID create(UUID clubId, ClubPollRequest request) {
    UUID id = jdbcClient.sql("""
            INSERT INTO club_poll (club_id, question, multiple, anonymous, closes_at)
            VALUES (:clubId, :question, :multiple, :anonymous, :closesAt) RETURNING id""")
        .param("clubId", clubId).param("question", request.question()).param("multiple", request.multiple())
        .param("anonymous", request.anonymous()).param("closesAt", toTimestamp(request.closesAt()), Types.TIMESTAMP)
        .query(UUID.class).single();
    addOptions(id, request.options());
    return id;
  }

  /** 아무도 고르지 않았을 때만 부른다 */
  public void update(UUID id, ClubPollRequest request) {
    jdbcClient.sql("UPDATE club_poll SET question = :question, multiple = :multiple, anonymous = :anonymous WHERE id = :id")
        .param("question", request.question()).param("multiple", request.multiple()).param("anonymous", request.anonymous()).param("id", id)
        .update();
    jdbcClient.sql("DELETE FROM club_poll_option WHERE poll_id = :id").param("id", id).update();
    addOptions(id, request.options());
  }

  public void changeClosesAt(UUID id, Instant closesAt) {
    jdbcClient.sql("UPDATE club_poll SET closes_at = :closesAt WHERE id = :id")
        .param("closesAt", toTimestamp(closesAt), Types.TIMESTAMP).param("id", id)
        .update();
  }

  public void close(UUID id) {
    jdbcClient.sql("UPDATE club_poll SET closes_at = clock_timestamp() WHERE id = :id").param("id", id).update();
  }

  public void delete(UUID id) {
    jdbcClient.sql("DELETE FROM club_poll WHERE id = :id").param("id", id).update();
  }

  public void vote(Collection<UUID> optionIds, UUID memberId) {
    jdbcClient.sql("INSERT INTO club_poll_vote (option_id, member_id) SELECT id, :memberId FROM club_poll_option WHERE id IN (:optionIds)")
        .param("memberId", memberId).param("optionIds", optionIds)
        .update();
  }

  public void clearVotes(UUID id, UUID memberId) {
    jdbcClient.sql("""
            DELETE FROM club_poll_vote v USING club_poll_option o WHERE o.id = v.option_id AND o.poll_id = :id AND v.member_id = :memberId""")
        .param("id", id).param("memberId", memberId)
        .update();
  }

  public void markReminded(UUID id, LocalDate today) {
    jdbcClient.sql("UPDATE club_poll SET reminded_on = :today WHERE id = :id").param("today", today).param("id", id).update();
  }

  /** 부원도 운영진도 아니면 고른 것을 지운다 */
  public void deleteOutsider(UUID clubId, UUID memberId) {
    jdbcClient.sql("""
            DELETE FROM club_poll_vote v USING club_poll_option o, club_poll l
            WHERE o.id = v.option_id AND l.id = o.poll_id AND l.club_id = :clubId AND v.member_id = :memberId
              AND NOT EXISTS (SELECT 1 FROM club_person p WHERE p.club_id = :clubId AND p.member_id = :memberId)""")
        .param("clubId", clubId).param("memberId", memberId)
        .update();
  }

  private void addOptions(UUID id, List<String> options) {
    IntStream.range(0, options.size()).forEach(position ->
        jdbcClient.sql("INSERT INTO club_poll_option (poll_id, content, position) VALUES (:id, :content, :position)")
            .param("id", id).param("content", options.get(position)).param("position", position)
            .update());
  }

  private Timestamp toTimestamp(Instant instant) {
    return instant == null ? null : Timestamp.from(instant);
  }
}
