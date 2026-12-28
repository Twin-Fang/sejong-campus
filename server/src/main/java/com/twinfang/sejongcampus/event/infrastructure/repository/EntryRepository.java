package com.twinfang.sejongcampus.event.infrastructure.repository;

import static com.twinfang.sejongcampus.common.infrastructure.repository.SearchSql.matches;

import com.twinfang.sejongcampus.common.core.SearchText;
import com.twinfang.sejongcampus.event.core.EntryStatus;
import com.twinfang.sejongcampus.event.infrastructure.repository.EntryQueueRepository.Applied;
import com.twinfang.sejongcampus.member.core.Avatar;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 신청 한 건 한 건. 여럿을 바꾸는 일은 행사를 잠근 뒤에 부른다 */
@Repository
@RequiredArgsConstructor
public class EntryRepository {

  private static final String SUSPENDED = """
      EXISTS (SELECT 1 FROM suspension s WHERE s.student_id = m.student_id AND s.scope = 'SERVICE'
        AND s.lifted_at IS NULL AND (s.ends_at IS NULL OR s.ends_at > now()))""";
  // 탈퇴한 당첨자의 자리는 비어 있다. 이미 받은 사람이 탈퇴하면 자리는 찬 채로 둔다
  private static final String SEATED = "(n.status = 'RECEIVED' OR (n.status = 'WON' AND n.member_id IS NOT NULL))";
  private static final String IN_LINE = "n.status = 'WAITING' AND n.rank IS NOT NULL AND n.member_id IS NOT NULL";
  private static final String SELECT_MINE = """
      SELECT n.id, n.event_id, n.number, n.rank, n.status, n.promoted_at, n.received_at,
        CASE WHEN n.status = 'WAITING' AND n.rank IS NOT NULL THEN (SELECT count(*) FROM entry w WHERE w.event_id = n.event_id
          AND w.status = 'WAITING' AND w.member_id IS NOT NULL AND w.rank <= n.rank) END AS waiting_order
      FROM entry n WHERE n.member_id = :memberId""";
  private static final String SELECT_PERSON = """
      SELECT n.id, n.event_id, m.name, m.major, m.student_id, m.avatar, m.photo_url, n.number, n.rank, n.status, n.promoted_at, n.received_at
      FROM entry n JOIN member m ON m.id = n.member_id WHERE\s""";

  private final JdbcClient jdbcClient;

  /** 내 신청. waitingOrder는 다음 순번에서 몇 번째인지다 */
  public record MyEntry(UUID id, UUID eventId, int number, Integer rank, EntryStatus status, Instant promotedAt, Instant receivedAt,
      Integer waitingOrder) {
  }

  /** 운영진에게 보이는 신청한 사람 */
  public record PersonRow(UUID id, UUID eventId, String name, String major, String studentId, Avatar avatar, String photoUrl, int number, Integer rank,
      EntryStatus status, Instant promotedAt, Instant receivedAt) {
  }

  /** seated는 받았거나 받을 사람, waiting은 다음 순번이다 */
  public record Counts(int applied, int seated, int received, int waiting) {
  }

  public record NumberRow(UUID memberId, int number) {
  }

  /** 받지 않은 당첨자 */
  public record WonRow(UUID id, Instant promotedAt) {
  }

  /**
   * 받은 신청을 한 번에 쓴다. 이미 쓴 것은 건너뛰고, 탈퇴한 회원은 넣지 않는다.
   * ranked이면 신청한 순서가 곧 정한 순서라 capacity까지 당첨이다. 번호가 겹쳐 쓰지 못한 것은 findMissing이 준다
   */
  public void save(UUID eventId, Collection<Applied> applied, boolean ranked, int capacity) {
    List<Applied> rows = List.copyOf(applied);
    jdbcClient.sql("""
            INSERT INTO entry (event_id, member_id, number, rank, status, applied_at)
            SELECT :eventId, m.id, a.number, CASE WHEN :ranked THEN a.number END,
              CASE WHEN %s THEN 'EXCLUDED' WHEN :ranked AND a.number <= :capacity THEN 'WON' ELSE 'WAITING' END,
              to_timestamp(a.applied_at / 1000.0)
            FROM unnest(CAST(:memberIds AS uuid[]), CAST(:numbers AS int[]), CAST(:appliedAts AS bigint[])) AS a(member_id, number, applied_at)
            JOIN member m ON m.id = a.member_id
            ON CONFLICT DO NOTHING""".formatted(SUSPENDED))
        .param("memberIds", toArray(rows.stream().map(Applied::memberId).toList()))
        .param("numbers", rows.stream().map(Applied::number).toArray(Integer[]::new))
        .param("appliedAts", rows.stream().map(it -> it.appliedAt().toEpochMilli()).toArray(Long[]::new))
        .param("eventId", eventId).param("ranked", ranked).param("capacity", capacity)
        .update();
  }

  public List<UUID> findMissing(UUID eventId, Collection<Applied> applied) {
    return jdbcClient.sql("""
            SELECT m.id FROM member m WHERE m.id = ANY(CAST(:memberIds AS uuid[]))
              AND NOT EXISTS (SELECT 1 FROM entry n WHERE n.event_id = :eventId AND n.member_id = m.id)""")
        .param("eventId", eventId).param("memberIds", toArray(applied.stream().map(Applied::memberId).toList()))
        .query(UUID.class).list();
  }

  public int findLastNumber(UUID eventId) {
    return jdbcClient.sql("SELECT COALESCE(max(number), 0) FROM entry WHERE event_id = :eventId").param("eventId", eventId)
        .query(Integer.class).single();
  }

  public List<NumberRow> findNumbers(UUID eventId) {
    return jdbcClient.sql("SELECT member_id, number FROM entry WHERE event_id = :eventId AND member_id IS NOT NULL")
        .param("eventId", eventId)
        .query(NumberRow.class).list();
  }

  public Optional<MyEntry> findMine(UUID eventId, UUID memberId) {
    return jdbcClient.sql(SELECT_MINE + " AND n.event_id = :eventId").param("eventId", eventId).param("memberId", memberId)
        .query(MyEntry.class).optional();
  }

  public List<MyEntry> findMine(Collection<UUID> eventIds, UUID memberId) {
    return jdbcClient.sql(SELECT_MINE + " AND n.event_id = ANY(CAST(:eventIds AS uuid[]))")
        .param("eventIds", toArray(eventIds)).param("memberId", memberId)
        .query(MyEntry.class).list();
  }

  public Counts count(UUID eventId) {
    return jdbcClient.sql("""
            SELECT count(*) AS applied, count(*) FILTER (WHERE %s) AS seated, count(*) FILTER (WHERE n.status = 'RECEIVED') AS received,
              count(*) FILTER (WHERE %s) AS waiting
            FROM entry n WHERE n.event_id = :eventId AND n.status <> 'EXCLUDED'""".formatted(SEATED, IN_LINE))
        .param("eventId", eventId)
        .query(Counts.class).single();
  }

  public List<WonRow> findWon(UUID eventId) {
    return jdbcClient.sql("SELECT id, promoted_at FROM entry WHERE event_id = :eventId AND status = 'WON' AND member_id IS NOT NULL")
        .param("eventId", eventId)
        .query(WonRow.class).list();
  }

  /** 기다리던 사람 가운데 그사이 정지된 학생을 뺀다 */
  public void excludeSuspended(UUID eventId) {
    jdbcClient.sql("UPDATE entry n SET status = 'EXCLUDED' FROM member m WHERE m.id = n.member_id AND n.event_id = :eventId "
            + "AND n.status = 'WAITING' AND " + SUSPENDED)
        .param("eventId", eventId)
        .update();
  }

  /** 아직 정하지 않은 신청을 신청한 순서로 준다 */
  public List<UUID> findUndecided(UUID eventId) {
    return jdbcClient.sql("""
            SELECT id FROM entry WHERE event_id = :eventId AND status = 'WAITING' AND rank IS NULL AND member_id IS NOT NULL
            ORDER BY number""")
        .param("eventId", eventId)
        .query(UUID.class).list();
  }

  /** 정한 순서를 적고 capacity까지 당첨으로 바꾼다. 당첨된 회원을 준다 */
  public List<UUID> decide(List<UUID> arranged, int capacity) {
    jdbcClient.sql("""
            UPDATE entry n SET rank = a.rank, status = CASE WHEN a.rank <= :capacity THEN 'WON' ELSE 'WAITING' END
            FROM unnest(CAST(:ids AS uuid[])) WITH ORDINALITY AS a(id, rank) WHERE n.id = a.id AND n.status = 'WAITING'""")
        .param("ids", toArray(arranged)).param("capacity", capacity)
        .update();
    return jdbcClient.sql("SELECT member_id FROM entry WHERE id = ANY(CAST(:ids AS uuid[])) AND status = 'WON'")
        .param("ids", toArray(arranged))
        .query(UUID.class).list();
  }

  /** 늘어난 수량 안에 든 다음 순번을 당첨으로 바꾸고 그 회원을 준다 */
  public List<UUID> promoteWithin(UUID eventId, int capacity) {
    return jdbcClient.sql("UPDATE entry n SET status = 'WON', promoted_at = now() WHERE n.event_id = :eventId AND n.rank <= :capacity AND "
            + IN_LINE + " RETURNING n.member_id")
        .param("eventId", eventId).param("capacity", capacity)
        .query(UUID.class).list();
  }

  /** 앞에서부터 size명을 당첨으로 바꾸고 그 회원을 준다 */
  public List<UUID> promoteNext(UUID eventId, int size) {
    return jdbcClient.sql("""
            UPDATE entry SET status = 'WON', promoted_at = now()
            WHERE id IN (SELECT n.id FROM entry n WHERE n.event_id = :eventId AND %s ORDER BY n.rank LIMIT :size)
            RETURNING member_id""".formatted(IN_LINE))
        .param("eventId", eventId).param("size", size)
        .query(UUID.class).list();
  }

  /** 그사이 받은 사람은 그대로 둔다 */
  public int markMissed(Collection<UUID> ids) {
    return jdbcClient.sql("UPDATE entry SET status = 'MISSED' WHERE id = ANY(CAST(:ids AS uuid[])) AND status = 'WON'")
        .param("ids", toArray(ids))
        .update();
  }

  /** 받을 차례가 아니거나 이미 받았으면 false다. 두 명이 동시에 확인해도 한 번만 참이다 */
  public boolean receive(UUID id) {
    return jdbcClient.sql("UPDATE entry SET status = 'RECEIVED', received_at = now() WHERE id = :id AND status = 'WON'")
        .param("id", id)
        .update() > 0;
  }

  /** 정하기 전이거나 기다리거나 당첨된 신청만 취소한다 */
  public boolean cancel(UUID eventId, UUID memberId) {
    return jdbcClient.sql("""
            UPDATE entry SET status = 'CANCELED' WHERE event_id = :eventId AND member_id = :memberId AND status IN ('WAITING', 'WON')""")
        .param("eventId", eventId).param("memberId", memberId)
        .update() > 0;
  }

  /** 행사를 취소하면 알릴 사람. 이미 취소했거나 넘어간 사람은 뺀다 */
  public List<UUID> findParticipants(UUID eventId) {
    return jdbcClient.sql("""
            SELECT member_id FROM entry WHERE event_id = :eventId AND member_id IS NOT NULL AND status IN ('WAITING', 'WON', 'RECEIVED')""")
        .param("eventId", eventId)
        .query(UUID.class).list();
  }

  public Optional<PersonRow> findPerson(UUID id) {
    return jdbcClient.sql(SELECT_PERSON + "n.id = :id").param("id", id).query(PersonRow.class).optional();
  }

  /** 이름이나 학과로 찾는다. 정한 순서가 먼저다 */
  public Page<PersonRow> findPeople(UUID eventId, String query, Pageable pageable) {
    String where = "n.event_id = :eventId AND n.status <> 'EXCLUDED' AND" + matches("m.name", "m.major");
    String[] patterns = SearchText.toWords(query).stream().map(SearchText::toPattern).toArray(String[]::new);
    List<PersonRow> found = jdbcClient.sql(SELECT_PERSON + where + "ORDER BY n.rank NULLS LAST, n.number LIMIT :size OFFSET :offset")
        .param("eventId", eventId).param("patterns", patterns)
        .param("size", pageable.getPageSize()).param("offset", pageable.getOffset())
        .query(PersonRow.class).list();
    long total = jdbcClient.sql("SELECT count(*) FROM entry n JOIN member m ON m.id = n.member_id WHERE " + where)
        .param("eventId", eventId).param("patterns", patterns)
        .query(Long.class).single();
    return new PageImpl<>(found, pageable, total);
  }

  /** 끝난 지 오래된 행사의 신청에서 누구였는지를 지운다 */
  public void clearOldMembers(Instant endedBefore) {
    jdbcClient.sql("""
            UPDATE entry n SET member_id = NULL FROM entry_event e
            WHERE e.id = n.event_id AND e.receive_ends_at < :endedBefore AND n.member_id IS NOT NULL""")
        .param("endedBefore", Timestamp.from(endedBefore))
        .update();
  }

  private String[] toArray(Collection<UUID> ids) {
    return ids.stream().map(UUID::toString).toArray(String[]::new);
  }
}
