package com.twinfang.sejongcampus.club.infrastructure.repository;

import com.fasterxml.jackson.annotation.JsonProperty;
import com.twinfang.sejongcampus.club.core.ClubGrade;
import com.twinfang.sejongcampus.club.core.ClubJoinClosedBy;
import com.twinfang.sejongcampus.member.core.Avatar;
import java.sql.Types;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 운영진, 부원, 저장, 넘기기 코드처럼 회원과 동아리를 잇는 자료 */
@Repository
@RequiredArgsConstructor
public class ClubMemberRepository {

  /** 모집이 끝나는 때. RecruitStatus.endsAt과 같다. 끝나는 날이 없으면 NULL이다 */
  private static final String ENDS_AT = "((%1$s.ends_on + COALESCE(%1$s.ends_time, TIME '24:00')) AT TIME ZONE 'Asia/Seoul')";
  private static final String STARTS_AT = "((%1$s.starts_on + COALESCE(%1$s.starts_time, TIME '00:00')) AT TIME ZONE 'Asia/Seoul')";

  /** 보이는 모집의 기간(period)과, 그 가운데 하나가 시작하거나 끝나는 때(turn) */
  private static final String PERIODS = """
      WITH period AS (SELECT p.id, %s AS starts_at, %s AS ends_at FROM club_post p
        WHERE p.club_id = :clubId AND p.type = 'RECRUIT' AND p.hidden_at IS NULL AND p.deleted_at IS NULL),
      turn AS (SELECT starts_at AS at FROM period UNION SELECT ends_at FROM period WHERE ends_at IS NOT NULL)
      """.formatted(STARTS_AT.formatted("p"), ENDS_AT.formatted("p"));
  private static final String OPEN_AT = "EXISTS (SELECT 1 FROM period WHERE starts_at <= %1$s AND (ends_at IS NULL OR ends_at > %1$s))";

  private final JdbcClient jdbcClient;

  public record Manager(UUID id, UUID memberId, String studentId, String name, ClubGrade grade) {
  }

  public record ManagedClub(UUID clubId, String name, ClubGrade grade) {

    /** 0.70.0 앱은 grade를 모르고 role을 꼭 읽는다. 앱의 최소 버전을 0.72.0으로 올린 뒤 지운다 */
    @JsonProperty
    public String role() {
      return grade.getLabel();
    }
  }

  /** 관리자가 보는 부원 */
  public record ClubMember(UUID id, UUID memberId, String studentId, String name, String major, Instant joinedAt) {
  }

  /** 명단의 한 줄. grade는 부원이면 null이다 */
  public record PersonRow(UUID id, UUID memberId, String studentId, String name, String major, Avatar avatar, String photoUrl, ClubGrade grade,
      Instant joinedAt) {
  }

  public record JoinedClub(UUID clubId, String name) {
  }

  /** grade가 비어 있으면 권한을 고르기 전에 낸 신청이고 role이 직접 적은 글이다. presidentName은 지금 회장이다 */
  public record PendingApplication(UUID id, UUID clubId, String clubName, String studentId, String memberName, String major,
      String role, ClubGrade grade, String presidentName, String evidence, Instant createdAt) {
  }

  /** started는 이미 시작했는지다 */
  public record SavedRecruit(UUID memberId, String clubName, LocalDate startsOn, LocalDate endsOn, LocalTime endsTime, boolean started) {
  }

  /** 가입 신청 받기의 지금 상태. closedBy는 끈 까닭이고 켜져 있으면 null이다. changesAt은 모집에 맞춰 저절로 바뀔 때이고 없으면 null이다 */
  public record JoinState(ClubJoinClosedBy closedBy, Instant changesAt) {
  }

  /** 부원이나 운영진 한 사람이 읽었거나 답했는지 */
  public record PersonState(UUID memberId, String studentId, String major, String name, Avatar avatar, String photoUrl, boolean done) {
  }

  public String getClubName(UUID clubId) {
    return jdbcClient.sql("SELECT name FROM club WHERE id = :clubId").param("clubId", clubId).query(String.class).single();
  }

  /** 부원이거나 운영진인 동아리를 이름 순서로 준다 */
  public List<UUID> findClubIds(UUID memberId) {
    return jdbcClient.sql("SELECT c.id FROM club_person p JOIN club c ON c.id = p.club_id WHERE p.member_id = :memberId ORDER BY c.name")
        .param("memberId", memberId)
        .query(UUID.class).list();
  }

  /** 부원과 운영진을 합친 사람 수 */
  public int countPeople(UUID clubId) {
    return jdbcClient.sql("SELECT count(*) FROM club_person WHERE club_id = :clubId").param("clubId", clubId).query(Integer.class).single();
  }

  /** 소속과 채팅방이 바뀌는 동안 같은 동아리의 다른 변경을 기다리게 한다. 동아리를 가리키는 줄을 넣는 일은 막지 않는다 */
  public void lock(UUID clubId) {
    jdbcClient.sql("SELECT id FROM club WHERE id = :clubId FOR NO KEY UPDATE").param("clubId", clubId).query(UUID.class).optional();
  }

  public boolean existsMember(UUID clubId, UUID memberId) {
    return jdbcClient.sql("SELECT EXISTS (SELECT 1 FROM club_member WHERE club_id = :clubId AND member_id = :memberId)")
        .param("clubId", clubId).param("memberId", memberId)
        .query(Boolean.class).single();
  }

  public Optional<UUID> findMemberId(UUID clubId, UUID id) {
    return jdbcClient.sql("SELECT member_id FROM club_member WHERE id = :id AND club_id = :clubId")
        .param("id", id).param("clubId", clubId)
        .query(UUID.class).optional();
  }

  public List<JoinedClub> findJoined(UUID memberId) {
    return jdbcClient.sql("""
            SELECT m.club_id, c.name FROM club_member m JOIN club c ON c.id = m.club_id
            WHERE m.member_id = :memberId ORDER BY c.name""")
        .param("memberId", memberId)
        .query(JoinedClub.class).list();
  }

  public List<ClubMember> findMembers(UUID clubId) {
    return jdbcClient.sql("""
            SELECT m.id, m.member_id, b.student_id, b.name, b.major, m.created_at AS joined_at
            FROM club_member m JOIN member b ON b.id = m.member_id WHERE m.club_id = :clubId ORDER BY b.student_id""")
        .param("clubId", clubId)
        .query(ClubMember.class).list();
  }

  public List<PersonRow> findPeople(UUID clubId) {
    return jdbcClient.sql("""
            SELECT m.id, m.member_id, b.student_id, b.name, b.major, b.avatar, b.photo_url, NULL AS grade, m.created_at AS joined_at
            FROM club_member m JOIN member b ON b.id = m.member_id WHERE m.club_id = :clubId ORDER BY b.student_id""")
        .param("clubId", clubId)
        .query(PersonRow.class).list();
  }

  public List<PersonRow> findManagerPeople(UUID clubId) {
    return jdbcClient.sql("""
            SELECT m.id, m.member_id, b.student_id, b.name, b.major, b.avatar, b.photo_url, m.grade, m.created_at AS joined_at
            FROM club_manager m JOIN member b ON b.id = m.member_id WHERE m.club_id = :clubId ORDER BY m.created_at""")
        .param("clubId", clubId)
        .query(PersonRow.class).list();
  }

  /** 이미 부원이면 false다. 기다리던 가입 신청이 있으면 함께 지운다 */
  public boolean addMember(UUID clubId, UUID memberId) {
    deleteJoinRequest(clubId, memberId);
    return jdbcClient.sql("INSERT INTO club_member (club_id, member_id) VALUES (:clubId, :memberId) ON CONFLICT DO NOTHING")
        .param("clubId", clubId).param("memberId", memberId)
        .update() > 0;
  }

  /** 부원이 아니었으면 false다 */
  public boolean removeMember(UUID clubId, UUID memberId) {
    return jdbcClient.sql("DELETE FROM club_member WHERE club_id = :clubId AND member_id = :memberId")
        .param("clubId", clubId).param("memberId", memberId)
        .update() > 0;
  }

  /** id는 부원이나 운영진 명단의 줄이다 */
  public Optional<UUID> findPersonId(UUID clubId, UUID id) {
    return jdbcClient.sql("""
            SELECT member_id FROM club_member WHERE id = :id AND club_id = :clubId
            UNION SELECT member_id FROM club_manager WHERE id = :id AND club_id = :clubId""")
        .param("id", id).param("clubId", clubId)
        .query(UUID.class).optional();
  }

  public Optional<ClubGrade> findGrade(UUID clubId, UUID memberId) {
    return jdbcClient.sql("SELECT grade FROM club_manager WHERE club_id = :clubId AND member_id = :memberId")
        .param("clubId", clubId).param("memberId", memberId)
        .query(ClubGrade.class).optional();
  }

  public List<ManagedClub> findManaged(UUID memberId) {
    return jdbcClient.sql("""
            SELECT m.club_id, c.name, m.grade FROM club_manager m JOIN club c ON c.id = m.club_id
            WHERE m.member_id = :memberId ORDER BY c.name""")
        .param("memberId", memberId)
        .query(ManagedClub.class).list();
  }

  public List<Manager> findManagers(UUID clubId) {
    return jdbcClient.sql("""
            SELECT m.id, m.member_id, b.student_id, b.name, m.grade FROM club_manager m JOIN member b ON b.id = m.member_id
            WHERE m.club_id = :clubId ORDER BY m.created_at""")
        .param("clubId", clubId)
        .query(Manager.class).list();
  }

  private void deleteJoinRequest(UUID clubId, UUID memberId) {
    jdbcClient.sql("DELETE FROM club_join_request WHERE club_id = :clubId AND member_id = :memberId")
        .param("clubId", clubId).param("memberId", memberId)
        .update();
  }

  /** 이미 운영진이면 권한을 바꾼다. role은 이전 서버가 읽으므로 권한의 이름을 넣는다. 기다리던 가입 신청이 있으면 함께 지운다 */
  public void saveManager(UUID clubId, UUID memberId, ClubGrade grade) {
    deleteJoinRequest(clubId, memberId);
    jdbcClient.sql("""
            INSERT INTO club_manager (club_id, member_id, role, grade) VALUES (:clubId, :memberId, :role, :grade)
            ON CONFLICT (club_id, member_id) DO UPDATE SET role = EXCLUDED.role, grade = EXCLUDED.grade""")
        .param("clubId", clubId).param("memberId", memberId).param("role", grade.getLabel()).param("grade", grade.name())
        .update();
  }

  public Optional<UUID> findPresidentId(UUID clubId) {
    return jdbcClient.sql("SELECT member_id FROM club_manager WHERE club_id = :clubId AND grade = 'PRESIDENT'")
        .param("clubId", clubId)
        .query(UUID.class).optional();
  }

  public Optional<String> findInviteCode(UUID clubId) {
    return jdbcClient.sql("SELECT invite_code FROM club WHERE id = :clubId AND invite_code IS NOT NULL")
        .param("clubId", clubId)
        .query(String.class).optional();
  }

  /** 가입 신청을 받는지. 초대 링크가 없으면 꺼진 것이다 */
  public boolean isAcceptingJoinRequests(UUID clubId) {
    return findInviteCode(clubId).isPresent() && getJoinState(clubId).closedBy() == null;
  }

  /**
   * 마지막으로 정한 때(join_opened_at) 뒤에 시작하거나 끝난 모집이 없으면 그때 정한 값 그대로다. 있으면 지금 열린 모집이 있는지를 따른다.
   * 다음에 바뀌는 때는 시작과 마감 가운데 켜짐과 꺼짐이 지금과 달라지는 첫 번째다
   */
  public JoinState getJoinState(UUID clubId) {
    return jdbcClient.sql(PERIODS + """
            , state AS (SELECT CASE WHEN EXISTS (SELECT 1 FROM turn WHERE at > c.join_opened_at AND at <= now())
                THEN CASE WHEN NOT %s THEN 'RECRUIT_END' END ELSE c.join_closed_by END AS closed_by FROM club c WHERE c.id = :clubId)
            SELECT closed_by, (SELECT min(at) FROM turn WHERE at > now() AND %s = (closed_by IS NOT NULL)) AS changes_at FROM state"""
            .formatted(OPEN_AT.formatted("now()"), OPEN_AT.formatted("turn.at")))
        .param("clubId", clubId)
        .query(JoinState.class).single();
  }

  public boolean existsOtherOpenRecruit(UUID clubId, UUID postId) {
    return jdbcClient.sql(PERIODS + "SELECT EXISTS (SELECT 1 FROM period WHERE id <> :postId AND starts_at <= now() AND (ends_at IS NULL OR ends_at > now()))")
        .param("clubId", clubId).param("postId", postId)
        .query(Boolean.class).single();
  }

  /** closedBy가 null이면 켠다. 다음 모집이 시작하거나 끝날 때까지 이 값을 쓴다 */
  public void changeJoinClosedBy(UUID clubId, ClubJoinClosedBy closedBy) {
    jdbcClient.sql("UPDATE club SET join_closed_by = :closedBy, join_opened_at = now() WHERE id = :clubId")
        .param("clubId", clubId).param("closedBy", closedBy == null ? null : closedBy.name(), Types.VARCHAR)
        .update();
  }

  /** code가 null이면 초대 링크를 지운다 */
  public void changeInviteCode(UUID clubId, String code) {
    jdbcClient.sql("UPDATE club SET invite_code = :code WHERE id = :clubId")
        .param("clubId", clubId).param("code", code, Types.VARCHAR)
        .update();
  }

  public Optional<UUID> findClubIdByInviteCode(String code) {
    return jdbcClient.sql("SELECT id FROM club WHERE invite_code = :code")
        .param("code", code)
        .query(UUID.class).optional();
  }

  public int removeManager(UUID clubId, UUID memberId) {
    return jdbcClient.sql("DELETE FROM club_manager WHERE club_id = :clubId AND member_id = :memberId")
        .param("clubId", clubId).param("memberId", memberId)
        .update();
  }

  public List<UUID> findSaved(UUID memberId) {
    return jdbcClient.sql("SELECT club_id FROM saved_club WHERE member_id = :memberId")
        .param("memberId", memberId)
        .query(UUID.class).list();
  }

  public void save(UUID clubId, UUID memberId) {
    jdbcClient.sql("INSERT INTO saved_club (club_id, member_id) VALUES (:clubId, :memberId) ON CONFLICT DO NOTHING")
        .param("clubId", clubId).param("memberId", memberId)
        .update();
  }

  public void unsave(UUID clubId, UUID memberId) {
    jdbcClient.sql("DELETE FROM saved_club WHERE club_id = :clubId AND member_id = :memberId")
        .param("clubId", clubId).param("memberId", memberId)
        .update();
  }

  public void createCode(UUID memberId, String code) {
    jdbcClient.sql("INSERT INTO club_transfer_code (member_id, code) VALUES (:memberId, :code) ON CONFLICT (member_id) DO NOTHING")
        .param("memberId", memberId).param("code", code)
        .update();
  }

  public String getCode(UUID memberId) {
    return jdbcClient.sql("SELECT code FROM club_transfer_code WHERE member_id = :memberId")
        .param("memberId", memberId)
        .query(String.class).single();
  }

  public Optional<UUID> findByCode(String code) {
    return jdbcClient.sql("SELECT member_id FROM club_transfer_code WHERE code = :code")
        .param("code", code)
        .query(UUID.class).optional();
  }

  public List<PendingApplication> findPending() {
    return jdbcClient.sql("""
            SELECT a.id, a.club_id, c.name AS club_name, b.student_id, b.name AS member_name, b.major, a.role, a.grade,
              (SELECT p.name FROM club_manager m JOIN member p ON p.id = m.member_id WHERE m.club_id = a.club_id AND m.grade = 'PRESIDENT') AS president_name,
              a.evidence, a.created_at
            FROM club_application a JOIN club c ON c.id = a.club_id JOIN member b ON b.id = a.member_id
            WHERE a.status = 'PENDING' ORDER BY a.created_at""")
        .query(PendingApplication.class).list();
  }

  /** 저장한 동아리의 모집 가운데 오늘 시작하거나, 오늘이나 closingOn에 끝나거나, 내일 0시에 끝나는 것. 0시 마감은 그날 아침이면 이미 끝나 전날 알린다 */
  public List<SavedRecruit> findRecruitsToNotify(LocalDate today, LocalDate closingOn) {
    return jdbcClient.sql("""
            SELECT s.member_id, c.name AS club_name, p.starts_on, p.ends_on, p.ends_time, p.started
            FROM saved_club s JOIN club c ON c.id = s.club_id JOIN (
              SELECT *, %s <= now() AS started FROM club_post
              WHERE ends_on IS NULL OR %s > now()) p ON p.club_id = c.id
            WHERE p.type = 'RECRUIT' AND p.hidden_at IS NULL AND p.deleted_at IS NULL AND p.starts_on <= :today
              AND (p.starts_on = :today OR p.ends_on IN (:today, :closingOn) OR (p.ends_on = :today + 1 AND p.ends_time = TIME '00:00'))
            ORDER BY p.ends_on NULLS LAST, c.name""".formatted(STARTS_AT.formatted("club_post"), ENDS_AT.formatted("club_post")))
        .param("today", today).param("closingOn", closingOn)
        .query(SavedRecruit.class).list();
  }
}
