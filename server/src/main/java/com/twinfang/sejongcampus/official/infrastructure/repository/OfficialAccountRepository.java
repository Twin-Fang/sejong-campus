package com.twinfang.sejongcampus.official.infrastructure.repository;

import com.twinfang.sejongcampus.member.core.Avatar;
import com.twinfang.sejongcampus.official.core.OfficialAccount;
import com.twinfang.sejongcampus.official.core.OfficialKind;
import com.twinfang.sejongcampus.official.core.OfficialRole;
import java.time.Duration;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 공식 계정과 맡은 학생. 동아리의 맡은 학생은 읽기만 하고 동아리에서 바꾼다 */
@Repository
@RequiredArgsConstructor
public class OfficialAccountRepository {

  private final JdbcClient jdbcClient;

  public record ManagedAccount(UUID id, OfficialRole role) {
  }

  public record Operator(UUID accountId, UUID memberId, String studentId, String name, String major, Avatar avatar, String photoUrl, OfficialRole role) {
  }

  public Optional<OfficialAccount> find(UUID id) {
    return jdbcClient.sql("SELECT * FROM official_account WHERE id = :id").param("id", id).query(OfficialAccount.class).optional();
  }

  public List<OfficialAccount> findAll() {
    return jdbcClient.sql("SELECT * FROM official_account").query(OfficialAccount.class).list();
  }

  /** 열려 있고 보는 학생이 차단하지 않은 계정 */
  public boolean isVisible(UUID id, UUID viewerId) {
    return jdbcClient.sql("SELECT EXISTS (SELECT 1 FROM official_account a WHERE a.id = :id AND " + OfficialSql.VISIBLE + ")")
        .param("id", id).param("viewerId", viewerId)
        .query(Boolean.class).single();
  }

  public List<ManagedAccount> findManaged(UUID memberId) {
    return jdbcClient.sql("SELECT account_id AS id, role FROM official_operator WHERE member_id = :memberId")
        .param("memberId", memberId)
        .query(ManagedAccount.class).list();
  }

  public Optional<OfficialRole> findRole(UUID id, UUID memberId) {
    return jdbcClient.sql("SELECT role FROM official_operator WHERE account_id = :id AND member_id = :memberId")
        .param("id", id).param("memberId", memberId)
        .query(OfficialRole.class).optional();
  }

  public List<Operator> findOperators(UUID id) {
    return findOperators().stream().filter(it -> it.accountId().equals(id)).toList();
  }

  public List<Operator> findOperators() {
    return jdbcClient.sql("""
            SELECT o.account_id, m.id AS member_id, m.student_id, m.name, m.major, m.avatar, m.photo_url, o.role
            FROM official_operator o JOIN member m ON m.id = o.member_id
            ORDER BY o.role NOT IN ('LEADER', 'PRESIDENT'), o.role <> 'VICE_PRESIDENT', m.name, m.id""")
        .query(Operator.class).list();
  }

  public UUID create(OfficialKind kind, String name, String introduction) {
    return jdbcClient.sql("INSERT INTO entry_group (kind, name, introduction) VALUES (:kind, :name, :introduction) RETURNING id")
        .param("kind", kind.name()).param("name", name).param("introduction", introduction)
        .query(UUID.class).single();
  }

  public void rename(UUID id, OfficialKind kind, String name) {
    jdbcClient.sql("UPDATE entry_group SET kind = :kind, name = :name WHERE id = :id")
        .param("id", id).param("kind", kind.name()).param("name", name)
        .update();
  }

  public void introduce(OfficialAccount account, String introduction) {
    jdbcClient.sql(account.kind() == OfficialKind.CLUB ? "UPDATE club SET summary = :introduction, updated_at = now() WHERE id = :id"
            : "UPDATE entry_group SET introduction = :introduction WHERE id = :id")
        .param("id", account.id()).param("introduction", introduction)
        .update();
  }

  /** 같은 단체의 맡은 학생을 바꾸는 일이 겹치지 않게 한다 */
  public void lock(UUID id) {
    jdbcClient.sql("SELECT id FROM entry_group WHERE id = :id FOR NO KEY UPDATE").param("id", id).query(UUID.class).optional();
  }

  /** 이미 맡고 있으면 false다 */
  public boolean addOperator(UUID id, UUID memberId) {
    return jdbcClient.sql("INSERT INTO entry_group_manager (group_id, member_id) VALUES (:id, :memberId) ON CONFLICT DO NOTHING")
        .param("id", id).param("memberId", memberId)
        .update() > 0;
  }

  public boolean removeOperator(UUID id, UUID memberId) {
    return jdbcClient.sql("DELETE FROM entry_group_manager WHERE group_id = :id AND member_id = :memberId")
        .param("id", id).param("memberId", memberId)
        .update() > 0;
  }

  /** 앞의 대표는 운영자로 남는다. 새 대표는 먼저 운영자여야 한다 */
  public void changeLeader(UUID id, UUID memberId) {
    jdbcClient.sql("UPDATE entry_group_manager SET leader = FALSE WHERE group_id = :id AND leader").param("id", id).update();
    jdbcClient.sql("UPDATE entry_group_manager SET leader = TRUE WHERE group_id = :id AND member_id = :memberId")
        .param("id", id).param("memberId", memberId)
        .update();
  }

  public void stop(UUID id, String reason) {
    jdbcClient.sql("""
            INSERT INTO official_account_status (account_id, stopped_at, stop_reason) VALUES (:id, now(), :reason)
            ON CONFLICT (account_id) DO UPDATE SET stopped_at = now(), stop_reason = EXCLUDED.stop_reason""")
        .param("id", id).param("reason", reason)
        .update();
  }

  /** 멈춤은 그대로 두고 지운 것만 적는다. 되돌리면 멈춰 있던 계정은 멈춘 채로 돌아온다 */
  public void delete(UUID id) {
    jdbcClient.sql("""
            INSERT INTO official_account_status (account_id, deleted_at) VALUES (:id, now())
            ON CONFLICT (account_id) DO UPDATE SET deleted_at = now(), purged_at = NULL""")
        .param("id", id)
        .update();
  }

  public void resume(UUID id) {
    jdbcClient.sql("UPDATE official_account_status SET stopped_at = NULL, stop_reason = NULL WHERE account_id = :id").param("id", id).update();
  }

  public void restore(UUID id) {
    jdbcClient.sql("UPDATE official_account_status SET deleted_at = NULL, purged_at = NULL WHERE account_id = :id").param("id", id).update();
  }

  /** 지운 지 keep이 지났고 아직 완전히 지우지 않은 계정 */
  public List<UUID> findExpired(Duration keep) {
    return jdbcClient.sql("""
            SELECT account_id FROM official_account_status
            WHERE purged_at IS NULL AND deleted_at < now() - make_interval(secs => :seconds)""")
        .param("seconds", keep.toSeconds())
        .query(UUID.class).list();
  }

  /** 아직 받을 것이 남은 행사가 있는지 */
  public boolean hasOngoingEvent(UUID id) {
    return jdbcClient.sql("SELECT EXISTS (SELECT 1 FROM entry_event WHERE group_id = :id AND canceled_at IS NULL AND receive_ends_at > now())")
        .param("id", id)
        .query(Boolean.class).single();
  }

  /**
   * 글, 스토리, 댓글, 학생 소식, 제휴, 팔로우, 차단, 신고, 맡은 학생을 지운다. 다른 학생의 답글이 달린 댓글은 줄을 두고 내용만 비운다.
   * 행사를 연 적이 있는 단체는 지난 행사와 신청 기록이 함께 지워지지 않게 줄을 남긴다. 동아리는 계정만 지우고, 동아리와 동아리의 학생 소식은 지우지 않는다(계정을 다시 열 때까지 소식은 보이지 않는다)
   */
  public void purge(UUID id) {
    List.of("""
            UPDATE stored_file SET kept = FALSE, deleted_at = coalesce(deleted_at, now()) WHERE purged_at IS NULL AND target_id IN (
              SELECT id FROM feed_post WHERE account_id = :id UNION ALL SELECT id FROM story WHERE account_id = :id
              UNION ALL SELECT id FROM student_news WHERE group_id = :id
              UNION ALL SELECT id FROM shop_deal WHERE account_id = :id)""",
        "DELETE FROM feed_post WHERE account_id = :id",
        "DELETE FROM story WHERE account_id = :id",
        "DELETE FROM student_news WHERE group_id = :id",
        "DELETE FROM shop_deal WHERE account_id = :id",
        """
            UPDATE feed_comment SET content = '', deleted_at = coalesce(deleted_at, now()), account_id = NULL, posted_by = NULL, deleted_by = NULL,
              hidden_reason = NULL WHERE account_id = :id""",
        "DELETE FROM official_follow WHERE account_id = :id",
        "DELETE FROM official_block WHERE account_id = :id",
        "DELETE FROM official_report WHERE account_id = :id",
        "DELETE FROM entry_group_manager WHERE group_id = :id",
        "UPDATE stored_file SET deleted_at = now() WHERE deleted_at IS NULL AND target_id IN (SELECT id FROM entry_group WHERE id = :id)",
        "UPDATE entry_group SET introduction = '' WHERE id = :id",
        "UPDATE official_account_status SET purged_at = now() WHERE account_id = :id",
        "DELETE FROM entry_group g WHERE g.id = :id AND NOT EXISTS (SELECT 1 FROM entry_event e WHERE e.group_id = g.id)",
        "DELETE FROM official_account_status WHERE account_id = :id AND NOT EXISTS (SELECT 1 FROM official_account WHERE id = :id)")
        .forEach(sql -> jdbcClient.sql(sql).param("id", id).update());
  }
}
