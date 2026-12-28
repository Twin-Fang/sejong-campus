package com.twinfang.sejongcampus.studentnews.infrastructure.repository;

import com.twinfang.sejongcampus.feed.application.dto.response.FeedMemberResponse;
import com.twinfang.sejongcampus.feed.infrastructure.repository.FeedWriter;
import com.twinfang.sejongcampus.member.core.AdmissionYear;
import com.twinfang.sejongcampus.member.core.Avatar;
import com.twinfang.sejongcampus.official.core.OfficialKind;
import com.twinfang.sejongcampus.official.infrastructure.repository.OfficialSql;
import com.twinfang.sejongcampus.studentnews.application.dto.response.AdminStudentNewsResponse.Applicant;
import com.twinfang.sejongcampus.studentnews.application.dto.response.MyStudentNewsResponse.Edit;
import com.twinfang.sejongcampus.studentnews.core.StudentNewsContent;
import com.twinfang.sejongcampus.studentnews.core.StudentNewsKind;
import com.twinfang.sejongcampus.studentnews.core.StudentNewsStatus;
import com.twinfang.sejongcampus.studentnews.core.StudentNewsTab;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.sql.Types;
import java.time.Instant;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class StudentNewsRepository {

  /** 멈추거나 지웠거나 보는 학생이 차단한 동아리나 단체의 소식이 아닌지 */
  private static final String SHOWN = "(a.id IS NULL OR " + OfficialSql.VISIBLE + ")";

  // 신청한 회원은 고친 내용이 있으면 그것을 낸 회원이다
  private static final String SELECT = """
      SELECT n.*, c.name AS club_name, m.name AS member_name, m.student_id AS member_student_id, m.major AS member_major, m.avatar AS member_avatar, m.photo_url AS member_photo_url,
        a.name AS group_name, a.kind AS group_kind, coalesce(a.open, TRUE) AS host_open,
        e.news_id AS edit_id, e.kind AS edit_kind, e.title AS edit_title, e.starts_at AS edit_starts_at, e.ends_at AS edit_ends_at, e.place AS edit_place,
        e.description AS edit_description, e.link_url AS edit_link_url, e.poster_ids AS edit_poster_ids, e.reason AS edit_reason, e.applied_at AS edit_applied_at,
        u.id AS applicant_id, u.student_id AS applicant_student_id, u.name AS applicant_name,
        EXISTS (SELECT 1 FROM student_news_save s WHERE s.news_id = n.id AND s.member_id = :viewerId) AS saved,
        EXISTS (SELECT 1 FROM student_news_report r WHERE r.news_id = n.id AND r.member_id = :viewerId) AS reported,
        (SELECT count(*) FROM student_news_report r WHERE r.news_id = n.id AND r.handled_at IS NULL) AS open_reports,
        coalesce(n.club_id IS NULL AND n.member_id = :viewerId, FALSE) OR """ + " " + OfficialSql.OPERATED + " AS mine, " + SHOWN + """
         AS shown
      FROM student_news n LEFT JOIN club c ON c.id = n.club_id LEFT JOIN member m ON m.id = n.member_id LEFT JOIN official_account a ON a.id = coalesce(n.group_id, n.club_id)
        LEFT JOIN student_news_edit e ON e.news_id = n.id
        LEFT JOIN member u ON u.id = CASE WHEN e.news_id IS NULL THEN coalesce(n.member_id, n.posted_by) ELSE coalesce(e.member_id, e.posted_by) END
      """;

  private static final String LIVE = " n.status = 'APPROVED' AND n.deleted_at IS NULL AND n.ends_at > now() ";

  private final JdbcClient jdbcClient;

  /**
   * member는 본인 이름으로 올렸을 때 보일 회원이고, clubId가 있으면 쓰지 않는다. applicant는 마지막으로 신청한 회원이다.
   * hostOpen은 올린 동아리나 단체의 계정이 멈추거나 지워지지 않았는지, shown은 보는 학생에게 보이는 계정인지다. 본인이나 세종캠퍼스의 이름이면 늘 참이다
   */
  public record NewsRow(UUID id, UUID clubId, String clubName, UUID groupId, String groupName, OfficialKind groupKind, boolean hostOpen, boolean shown,
      FeedMemberResponse member, StudentNewsStatus status, StudentNewsContent content,
      String reason, long version, Instant appliedAt, Instant deletedAt, String deleteReason, Edit edit, Applicant applicant, boolean saved, boolean reported,
      int openReports, boolean mine) {

    /** 올린 동아리나 단체의 계정. 본인이나 세종캠퍼스의 이름이면 null이다 */
    public UUID hostId() {
      return groupId == null ? clubId : groupId;
    }

    public boolean live() {
      return approved() && content.endsAt().isAfter(Instant.now());
    }

    /** 끝난 것까지 */
    public boolean approved() {
      return status == StudentNewsStatus.APPROVED && deletedAt == null;
    }

    /** 확인할 것이 있는지. 올라간 소식을 고친 것도 확인한다 */
    public boolean waiting() {
      return deletedAt == null && (status == StudentNewsStatus.PENDING || (edit != null && edit.reason() == null));
    }
  }

  /** 하고 있는 것을 끝나는 순서로, 그다음 곧 하는 것을 시작하는 순서로 준다 */
  public List<NewsRow> findLive(UUID viewerId) {
    return find("WHERE" + LIVE + "AND " + SHOWN + " ORDER BY n.starts_at > now(), CASE WHEN n.starts_at > now() THEN n.starts_at ELSE n.ends_at END, n.id", viewerId, Map.of());
  }

  public List<NewsRow> findSaved(UUID viewerId) {
    return find("""
        JOIN student_news_save v ON v.news_id = n.id AND v.member_id = :viewerId
        WHERE n.status = 'APPROVED' AND n.deleted_at IS NULL AND""" + " " + SHOWN + " ORDER BY n.ends_at <= now(), v.created_at DESC, n.id", viewerId, Map.of());
  }

  /** 본인 이름으로 올린 것과 운영하는 동아리, 맡은 단체의 것. 멈춘 동아리나 단체의 것은 다시 열릴 때까지 빠진다 */
  public List<NewsRow> findMine(UUID viewerId) {
    return find("""
        WHERE n.deleted_at IS NULL AND ((n.club_id IS NULL AND n.member_id = :viewerId)
          OR (a.open AND""" + " " + OfficialSql.OPERATED + """
        ))
        ORDER BY greatest(n.applied_at, e.applied_at) DESC, n.id""", viewerId, Map.of());
  }

  /** viewerId는 관리자가 볼 때 null이다 */
  public Optional<NewsRow> findById(UUID id, UUID viewerId) {
    return find("WHERE n.id = :id", viewerId, Map.of("id", id)).stream().findFirst();
  }

  /** 고치거나 처리하는 동안 잠근다 */
  public Optional<NewsRow> findForUpdate(UUID id, UUID viewerId) {
    jdbcClient.sql("SELECT id FROM student_news WHERE id = :id FOR UPDATE").param("id", id).query(UUID.class).optional();
    return findById(id, viewerId);
  }

  public Page<NewsRow> findTab(StudentNewsTab tab, Pageable pageable) {
    String order = tab == StudentNewsTab.REMOVED ? "coalesce(n.deleted_at, n.applied_at)" : "greatest(n.applied_at, e.applied_at)";
    return new PageImpl<>(find("WHERE" + where(tab) + "ORDER BY " + order + " DESC, n.id LIMIT :limit OFFSET :offset", null,
        Map.of("limit", pageable.getPageSize(), "offset", pageable.getOffset())), pageable, count(tab));
  }

  public long count(StudentNewsTab tab) {
    return jdbcClient.sql("SELECT count(*) FROM student_news n LEFT JOIN student_news_edit e ON e.news_id = n.id WHERE" + where(tab))
        .query(Long.class).single();
  }

  private String where(StudentNewsTab tab) {
    return switch (tab) {
      case PENDING -> " n.deleted_at IS NULL AND (n.status = 'PENDING' OR (e.news_id IS NOT NULL AND e.reason IS NULL)) ";
      case LIVE -> LIVE;
      case REJECTED -> " n.deleted_at IS NULL AND n.status = 'REJECTED' ";
      case ENDED -> " n.deleted_at IS NULL AND n.status = 'APPROVED' AND n.ends_at <= now() ";
      case REMOVED -> " (n.deleted_at IS NOT NULL OR n.status = 'HIDDEN') ";
    };
  }

  /** 같은 회원이 한꺼번에 여러 번 눌러도 하루 횟수를 넘지 않게 회원을 잠그고 센다. 지운 것도 센다 */
  public int countCreatedSince(UUID memberId, Instant since) {
    jdbcClient.sql("SELECT id FROM member WHERE id = :memberId FOR NO KEY UPDATE").param("memberId", memberId).query(UUID.class).optional();
    return jdbcClient.sql("SELECT count(*) FROM student_news WHERE (member_id = :memberId OR posted_by = :memberId) AND created_at >= :since")
        .param("memberId", memberId).param("since", toTime(since))
        .query(Integer.class).single();
  }

  /** writer의 accountId는 단체다. 동아리는 clubId로 받는다 */
  public UUID create(FeedWriter writer, UUID clubId, StudentNewsStatus status, StudentNewsContent content) {
    return jdbcClient.sql("""
            INSERT INTO student_news (member_id, club_id, group_id, posted_by, status, kind, title, starts_at, ends_at, place, description, link_url, poster_ids)
            VALUES (:memberId, :clubId, :groupId, :postedBy, :status, :kind, :title, :startsAt, :endsAt, :place, :description, :linkUrl, CAST(:posterIds AS uuid[]))
            RETURNING id""")
        .params(toParams(content)).param("memberId", writer.memberId(), Types.OTHER).param("clubId", clubId, Types.OTHER)
        .param("groupId", writer.accountId(), Types.OTHER).param("postedBy", writer.postedBy(), Types.OTHER).param("status", status.name())
        .query(UUID.class).single();
  }

  public void updateContent(UUID id, StudentNewsContent content) {
    jdbcClient.sql("""
            UPDATE student_news SET kind = :kind, title = :title, starts_at = :startsAt, ends_at = :endsAt, place = :place, description = :description,
              link_url = :linkUrl, poster_ids = CAST(:posterIds AS uuid[]), version = version + 1 WHERE id = :id""")
        .params(toParams(content)).param("id", id).update();
  }

  /** 올린 이름을 바꾼다. 단체가 되거나 단체가 아니게 되면 신청한 회원을 적는 칸도 함께 옮긴다 */
  public void changeHost(UUID id, UUID clubId, UUID groupId) {
    String moved = "member_id = CASE WHEN :grouped THEN NULL ELSE coalesce(member_id, posted_by) END, posted_by = CASE WHEN :grouped THEN coalesce(member_id, posted_by) END";
    jdbcClient.sql("UPDATE student_news SET club_id = :clubId, group_id = :groupId, " + moved + " WHERE id = :id")
        .param("clubId", clubId, Types.OTHER).param("groupId", groupId, Types.OTHER).param("grouped", groupId != null).param("id", id).update();
    jdbcClient.sql("UPDATE student_news_edit SET " + moved + " WHERE news_id = :id").param("grouped", groupId != null).param("id", id).update();
  }

  /** 처음부터 다시 확인받는다 */
  public void apply(UUID id, FeedWriter writer) {
    jdbcClient.sql("UPDATE student_news SET status = 'PENDING', reason = NULL, member_id = :memberId, posted_by = :postedBy, applied_at = now() WHERE id = :id")
        .param("memberId", writer.memberId(), Types.OTHER).param("postedBy", writer.postedBy(), Types.OTHER).param("id", id).update();
  }

  public void changeStatus(UUID id, StudentNewsStatus status, String reason) {
    jdbcClient.sql("UPDATE student_news SET status = :status, reason = :reason, version = version + 1 WHERE id = :id")
        .param("status", status.name()).param("reason", reason, Types.VARCHAR).param("id", id).update();
  }

  /** 올라간 소식을 고친 내용을 확인받을 때까지 따로 둔다 */
  public void saveEdit(UUID id, FeedWriter writer, StudentNewsContent content) {
    jdbcClient.sql("""
            INSERT INTO student_news_edit (news_id, member_id, posted_by, kind, title, starts_at, ends_at, place, description, link_url, poster_ids)
            VALUES (:id, :memberId, :postedBy, :kind, :title, :startsAt, :endsAt, :place, :description, :linkUrl, CAST(:posterIds AS uuid[]))
            ON CONFLICT (news_id) DO UPDATE SET member_id = EXCLUDED.member_id, posted_by = EXCLUDED.posted_by, kind = EXCLUDED.kind,
              title = EXCLUDED.title, starts_at = EXCLUDED.starts_at, ends_at = EXCLUDED.ends_at, place = EXCLUDED.place, description = EXCLUDED.description,
              link_url = EXCLUDED.link_url, poster_ids = EXCLUDED.poster_ids, reason = NULL, applied_at = now()""")
        .params(toParams(content)).param("id", id).param("memberId", writer.memberId(), Types.OTHER).param("postedBy", writer.postedBy(), Types.OTHER).update();
    raiseVersion(id);
  }

  public void rejectEdit(UUID id, String reason) {
    jdbcClient.sql("UPDATE student_news_edit SET reason = :reason WHERE news_id = :id").param("reason", reason).param("id", id).update();
    raiseVersion(id);
  }

  /** 고친 회원을 신청한 회원으로 옮긴다 */
  public void approveEdit(UUID id) {
    jdbcClient.sql("""
            UPDATE student_news n SET member_id = e.member_id, posted_by = e.posted_by, applied_at = e.applied_at
            FROM student_news_edit e WHERE n.id = :id AND e.news_id = n.id""")
        .param("id", id).update();
    deleteEdit(id);
  }

  public void deleteEdit(UUID id) {
    jdbcClient.sql("DELETE FROM student_news_edit WHERE news_id = :id").param("id", id).update();
  }

  /** reason은 관리자가 지울 때만 있다 */
  public void delete(UUID id, String reason) {
    jdbcClient.sql("UPDATE student_news SET deleted_at = now(), delete_reason = :reason, version = version + 1 WHERE id = :id")
        .param("reason", reason, Types.VARCHAR).param("id", id).update();
  }

  public void undelete(UUID id) {
    jdbcClient.sql("UPDATE student_news SET deleted_at = NULL, delete_reason = NULL, version = version + 1 WHERE id = :id").param("id", id).update();
  }

  public void purge(UUID id) {
    jdbcClient.sql("DELETE FROM student_news WHERE id = :id").param("id", id).update();
  }

  public List<UUID> findDeletedBefore(Instant before) {
    return jdbcClient.sql("SELECT id FROM student_news WHERE deleted_at < :before FOR UPDATE SKIP LOCKED").param("before", toTime(before)).query(UUID.class).list();
  }

  /** 지운 것까지 본인 이름으로 올린 모든 소식 */
  public List<UUID> findPersonal(UUID memberId) {
    return jdbcClient.sql("SELECT id FROM student_news WHERE member_id = :memberId AND club_id IS NULL").param("memberId", memberId).query(UUID.class).list();
  }

  public void save(UUID id, UUID memberId) {
    jdbcClient.sql("INSERT INTO student_news_save (news_id, member_id) VALUES (:id, :memberId) ON CONFLICT DO NOTHING")
        .param("id", id).param("memberId", memberId).update();
  }

  public void unsave(UUID id, UUID memberId) {
    jdbcClient.sql("DELETE FROM student_news_save WHERE news_id = :id AND member_id = :memberId").param("id", id).param("memberId", memberId).update();
  }

  private void raiseVersion(UUID id) {
    jdbcClient.sql("UPDATE student_news SET version = version + 1 WHERE id = :id").param("id", id).update();
  }

  private List<NewsRow> find(String rest, UUID viewerId, Map<String, ?> params) {
    return jdbcClient.sql(SELECT + rest).params(params).param("viewerId", viewerId, Types.OTHER).query((rs, row) -> toRow(rs)).list();
  }

  private Map<String, Object> toParams(StudentNewsContent it) {
    Map<String, Object> params = new HashMap<>();
    params.put("kind", it.kind().name());
    params.put("title", it.title());
    params.put("startsAt", toTime(it.startsAt()));
    params.put("endsAt", toTime(it.endsAt()));
    params.put("place", it.place());
    params.put("description", it.description());
    params.put("linkUrl", it.linkUrl());
    params.put("posterIds", it.posterIds().stream().map(UUID::toString).toArray(String[]::new));
    return params;
  }

  private OffsetDateTime toTime(Instant instant) {
    return instant.atOffset(ZoneOffset.UTC);
  }

  private NewsRow toRow(ResultSet rs) throws SQLException {
    UUID memberId = rs.getObject("member_id", UUID.class), applicantId = rs.getObject("applicant_id", UUID.class);
    String groupKind = rs.getString("group_kind");
    return new NewsRow(rs.getObject("id", UUID.class), rs.getObject("club_id", UUID.class), rs.getString("club_name"),
        rs.getObject("group_id", UUID.class), rs.getString("group_name"), groupKind == null ? null : OfficialKind.valueOf(groupKind),
        rs.getBoolean("host_open"), rs.getBoolean("shown"),
        memberId == null ? null : new FeedMemberResponse(memberId, rs.getString("member_name"), AdmissionYear.of(rs.getString("member_student_id")),
            rs.getString("member_major"), Avatar.valueOf(rs.getString("member_avatar")), rs.getString("member_photo_url")),
        StudentNewsStatus.valueOf(rs.getString("status")), toContent(rs, ""), rs.getString("reason"), rs.getLong("version"),
        toInstant(rs.getTimestamp(rs.getObject("edit_id") == null ? "applied_at" : "edit_applied_at")), toInstant(rs.getTimestamp("deleted_at")),
        rs.getString("delete_reason"), rs.getObject("edit_id") == null ? null : new Edit(toContent(rs, "edit_"), rs.getString("edit_reason")),
        applicantId == null ? null : new Applicant(applicantId, rs.getString("applicant_student_id"), rs.getString("applicant_name")),
        rs.getBoolean("saved"), rs.getBoolean("reported"), rs.getInt("open_reports"), rs.getBoolean("mine"));
  }

  private StudentNewsContent toContent(ResultSet rs, String prefix) throws SQLException {
    return new StudentNewsContent(StudentNewsKind.valueOf(rs.getString(prefix + "kind")), rs.getString(prefix + "title"),
        rs.getTimestamp(prefix + "starts_at").toInstant(), rs.getTimestamp(prefix + "ends_at").toInstant(), rs.getString(prefix + "place"),
        rs.getString(prefix + "description"), rs.getString(prefix + "link_url"), List.of((UUID[]) rs.getArray(prefix + "poster_ids").getArray()));
  }

  private Instant toInstant(Timestamp timestamp) {
    return timestamp == null ? null : timestamp.toInstant();
  }
}
