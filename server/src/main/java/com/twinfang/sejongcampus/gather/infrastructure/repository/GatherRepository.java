package com.twinfang.sejongcampus.gather.infrastructure.repository;

import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.common.core.SearchQuery;
import com.twinfang.sejongcampus.common.infrastructure.repository.SearchSql;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityVisibility;
import com.twinfang.sejongcampus.gather.application.dto.request.GatherJoinRequest;
import com.twinfang.sejongcampus.gather.application.dto.request.GatherRequest;
import com.twinfang.sejongcampus.gather.application.dto.response.GatherSummaryResponse;
import com.twinfang.sejongcampus.gather.application.dto.response.GatherSummaryResponse.Role;
import com.twinfang.sejongcampus.gather.core.GatherType;
import com.twinfang.sejongcampus.member.core.Avatar;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.util.Arrays;
import java.util.Collection;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

// 커뮤니티 글과 함께 읽어서 엔티티 없이 SQL로 읽고 쓴다
@Repository
@RequiredArgsConstructor
public class GatherRepository {

  // 이 게시판은 마이그레이션이 만든다
  public static final UUID BOARD_ID = UUID.fromString("5e1f0a3c-7b24-4c1d-9a60-987000000001");

  static final String FROM = " FROM gathering g JOIN community_post p ON p.id = g.post_id JOIN member m ON m.id = p.member_id ";
  private static final String PARTICIPANT_COUNT =
      "(SELECT count(*) FROM gathering_participant a WHERE a.post_id = g.post_id AND a.selected) + 1";
  // 스케줄러 없이 읽을 때 계산한다
  static final String CLOSED = "(g.closed_at IS NOT NULL OR g.deadline <= now() OR " + PARTICIPANT_COUNT + " >= g.capacity)";
  static final String NEWEST = "p.created_at DESC, p.id";
  /** 만날 시각이 가까운 것부터다. 끝난 글은 뒤에 둔다 */
  private static final String SOONEST = CLOSED + ", g.deadline, p.id";
  // SQL에 :viewerId가 있어야 한다. 관리자는 읽는 학생이 없어 null을 넣는다
  static final String COLUMNS = """
      SELECT g.*, p.title, p.content, p.member_id, p.author_display, p.created_at, m.student_id, m.major, m.name AS member_name, m.avatar,
        CASE WHEN p.author_display <> 'ANONYMOUS' THEN m.photo_url END AS photo_url,
        (SELECT count(*) FROM gathering_participant a WHERE a.post_id = g.post_id AND NOT a.selected) AS applicant_count,
        (SELECT a.selected FROM gathering_participant a WHERE a.post_id = g.post_id AND a.member_id = :viewerId) AS my_selected,
        coalesce(p.member_id = :viewerId, FALSE) AS mine,
        EXISTS (SELECT 1 FROM gathering_removal x WHERE x.post_id = g.post_id AND x.member_id = :viewerId AND x.restored_at IS NULL) AS removed,
      """ + PARTICIPANT_COUNT + " AS participant_count, " + CLOSED + " AS closed";
  private static final String SELECT = COLUMNS + FROM;
  // 만나서 하는 일이라, 글쓴이가 나를 차단했으면 그 글도 보이지 않는다
  private static final String VISIBLE = CommunityVisibility.POST + """
       AND NOT EXISTS (SELECT 1 FROM community_block k WHERE k.member_id = p.member_id AND k.blocked_member_id = :viewerId AND NOT k.anonymous)""";

  private final JdbcClient jdbcClient;

  public record Detail(GatherSummaryResponse item, String content, UUID authorId, AuthorDisplay authorDisplay, Avatar authorAvatar, String authorPhotoUrl) {
  }

  /** 참여하거나 지원한 학생. id는 회원이 아니라 참여의 것이다. profileOpen은 프로필을 공개했는지, blocked는 읽는 학생이 차단했는지다 */
  public record Participant(UUID id, UUID memberId, String name, Avatar avatar, String photoUrl, UUID roleId, String message, boolean selected, Instant createdAt,
      boolean profileOpen, boolean blocked) {
  }

  /** 글쓴이가 내보내서 이 글에 다시 들어오지 못하는 학생. id는 내보낸 기록의 것이다 */
  public record Removal(long id, UUID memberId, String name, Avatar avatar, String photoUrl, Instant removedAt) {
  }

  /** 곧 만나는 글과 함께하는 모든 학생 */
  public record Reminder(UUID postId, GatherType type, String title, String place, Instant deadline, List<UUID> memberIds) {
  }

  /** types가 비어 있으면 모든 종류다. openOnly면 끝난 글을 뺀다 */
  public Page<GatherSummaryResponse> findItems(List<GatherType> types, SearchQuery query, boolean openOnly, boolean soonFirst, UUID viewerId,
      Pageable pageable) {
    return find("g.type IN (:types) AND " + SearchSql.matches("p.title", "g.place", "g.course_name") + " AND (NOT :openOnly OR NOT " + CLOSED + ")",
        Map.of("types", types.stream().map(GatherType::name).toList(), "patterns", query.patternArray(), "openOnly", openOnly),
        viewerId, pageable, soonFirst ? SOONEST : NEWEST);
  }

  public Page<GatherSummaryResponse> findMine(UUID memberId, Pageable pageable) {
    return find("p.member_id = :viewerId", Map.of(), memberId, pageable, NEWEST);
  }

  /** 함께하거나 지원하고 기다리는 글 */
  public Page<GatherSummaryResponse> findJoined(UUID memberId, Pageable pageable) {
    return find("g.post_id IN (SELECT a.post_id FROM gathering_participant a WHERE a.member_id = :viewerId)", Map.of(), memberId, pageable, NEWEST);
  }

  /** 이 가운데 어디로든 가는, 자리가 남은 택시. 떠나는 시각이 가까운 순서다 */
  public List<GatherSummaryResponse> findTaxis(Collection<String> destinations, UUID viewerId, int limit) {
    return findTaxis("", Map.of("destinations", destinations), viewerId, limit);
  }

  /** 도착이 같고 from부터 until까지(두 끝을 포함한다) 떠나는 다른 학생의 택시 */
  public List<GatherSummaryResponse> findSimilarTaxis(String destination, Instant from, Instant until, UUID viewerId, int limit) {
    return findTaxis(" AND g.deadline BETWEEN :from AND :until AND p.member_id <> :viewerId",
        Map.of("destinations", List.of(destination), "from", Timestamp.from(from), "until", Timestamp.from(until)), viewerId, limit);
  }

  private List<GatherSummaryResponse> findTaxis(String condition, Map<String, ?> params, UUID viewerId, int limit) {
    return withRoles(jdbcClient.sql(SELECT + "WHERE g.type = 'TAXI' AND g.destination IN (:destinations) AND NOT " + CLOSED + condition
            + " AND " + VISIBLE + " ORDER BY g.deadline, p.id LIMIT :limit")
        .params(params).param("viewerId", viewerId).param("limit", limit)
        .query((rs, row) -> toSummary(rs)).list());
  }

  private Page<GatherSummaryResponse> find(String condition, Map<String, ?> params, UUID viewerId, Pageable pageable, String order) {
    String where = " WHERE " + condition + " AND " + VISIBLE;
    List<GatherSummaryResponse> items = jdbcClient.sql(SELECT + where + " ORDER BY " + order + " LIMIT :limit OFFSET :offset")
        .params(params).param("viewerId", viewerId)
        .param("limit", pageable.getPageSize()).param("offset", pageable.getOffset())
        .query((rs, row) -> toSummary(rs)).list();
    long total = jdbcClient.sql("SELECT count(*)" + FROM + where)
        .params(params).param("viewerId", viewerId)
        .query(Long.class).single();
    return new PageImpl<>(withRoles(items), pageable, total);
  }

  public Optional<Detail> findItem(UUID postId, UUID viewerId) {
    return jdbcClient.sql(SELECT + "WHERE g.post_id = :postId AND " + VISIBLE)
        .param("postId", postId).param("viewerId", viewerId)
        .query((rs, row) -> toDetail(rs)).optional()
        .map(detail -> new Detail(withRoles(List.of(detail.item())).getFirst(), detail.content(), detail.authorId(), detail.authorDisplay(),
            detail.authorAvatar(), detail.authorPhotoUrl()));
  }

  /** 글마다 따로 읽지 않고 한 번에 채운다 */
  List<GatherSummaryResponse> withRoles(List<GatherSummaryResponse> items) {
    List<UUID> ids = items.stream().filter(item -> item.type().hasRoles()).map(GatherSummaryResponse::id).toList();
    if (ids.isEmpty()) {
      return items;
    }
    Map<UUID, List<Role>> roles = jdbcClient.sql("""
            SELECT r.post_id, r.id, r.name, r.capacity,
              (SELECT count(*) FROM gathering_participant a WHERE a.role_id = r.id AND a.selected) AS count
            FROM gathering_role r WHERE r.post_id IN (:ids) ORDER BY r.sort_order""")
        .param("ids", ids)
        .query((rs, row) -> Map.entry(rs.getObject("post_id", UUID.class),
            new Role(rs.getObject("id", UUID.class), rs.getString("name"), rs.getInt("capacity"), rs.getInt("count"))))
        .list().stream()
        .collect(Collectors.groupingBy(Map.Entry::getKey, Collectors.mapping(Map.Entry::getValue, Collectors.toList())));
    return items.stream().map(item -> item.withRoles(roles.getOrDefault(item.id(), List.of()))).toList();
  }

  /** term과 courseName은 강의 팀플에만 있고 나머지는 null이다 */
  public void create(UUID postId, GatherRequest request, Term term, String courseName) {
    jdbcClient.sql("""
            INSERT INTO gathering (post_id, type, approval, capacity, deadline, place, departure, destination, fare,
              course_year, course_term, course_number, course_name, section, section_only)
            VALUES (:postId, :type, :approval, :capacity, :deadline, :place, :departure, :destination, :fare,
              :courseYear, :courseTerm, :courseNumber, :courseName, :section, :sectionOnly)""")
        .params(values(postId, request))
        .param("type", request.type().name())
        .param("approval", request.approval())
        .param("courseYear", term == null ? null : term.year())
        .param("courseTerm", term == null ? null : term.code())
        .param("courseNumber", request.courseNumber())
        .param("courseName", courseName)
        .param("section", request.section())
        .update();
    saveRoles(postId, request.roles());
  }

  /** 종류, 모으는 방법, 과목은 바꾸지 않는다. 때를 바꾸면 만나기 전에 다시 알린다 */
  public void update(UUID postId, GatherRequest request) {
    jdbcClient.sql("""
            UPDATE gathering SET capacity = :capacity, reminded_at = CASE WHEN deadline = :deadline THEN reminded_at END, deadline = :deadline,
              place = :place, departure = :departure, destination = :destination, fare = :fare, section_only = :sectionOnly
            WHERE post_id = :postId""")
        .params(values(postId, request))
        .update();
    saveRoles(postId, request.roles());
  }

  private Map<String, Object> values(UUID postId, GatherRequest request) {
    Map<String, Object> values = new HashMap<>();
    values.put("postId", postId);
    values.put("capacity", request.capacity());
    values.put("deadline", Timestamp.from(request.deadline()));
    values.put("place", request.place());
    values.put("departure", request.departure());
    values.put("destination", request.destination());
    values.put("fare", request.fare());
    values.put("sectionOnly", request.sectionOnly());
    return values;
  }

  // 이름이 같은 역할은 맡은 학생이 있어 그대로 두고 인원만 바꾼다
  private void saveRoles(UUID postId, List<GatherRequest.Role> roles) {
    if (roles.isEmpty()) {
      return;
    }
    jdbcClient.sql("DELETE FROM gathering_role WHERE post_id = :postId AND name NOT IN (:names)")
        .param("postId", postId).param("names", roles.stream().map(GatherRequest.Role::name).toList())
        .update();
    for (int order = 0; order < roles.size(); order++) {
      jdbcClient.sql("""
              INSERT INTO gathering_role (post_id, name, capacity, sort_order) VALUES (:postId, :name, :capacity, :order)
              ON CONFLICT (post_id, name) DO UPDATE SET capacity = excluded.capacity, sort_order = excluded.sort_order""")
          .param("postId", postId).param("name", roles.get(order).name()).param("capacity", roles.get(order).capacity()).param("order", order)
          .update();
    }
  }

  // 트랜잭션이 끝날 때까지 다른 학생의 참여와 글쓴이의 고르기가 기다린다
  public void lock(UUID postId) {
    jdbcClient.sql("SELECT post_id FROM gathering WHERE post_id = :postId FOR UPDATE").param("postId", postId).query(UUID.class).optional();
  }

  public void finish(UUID postId) {
    jdbcClient.sql("UPDATE gathering SET closed_at = now() WHERE post_id = :postId AND closed_at IS NULL").param("postId", postId).update();
  }

  public void join(UUID postId, UUID memberId, GatherJoinRequest request, boolean selected) {
    jdbcClient.sql("""
            INSERT INTO gathering_participant (post_id, member_id, role_id, message, selected)
            VALUES (:postId, :memberId, :roleId, :message, :selected)""")
        .param("postId", postId).param("memberId", memberId).param("roleId", request.roleId()).param("message", request.message())
        .param("selected", selected)
        .update();
  }

  // 참여하지 않은 학생이거나 지운 글이면 false다
  public boolean leave(UUID postId, UUID memberId) {
    return jdbcClient.sql("""
            DELETE FROM gathering_participant WHERE post_id = :postId AND member_id = :memberId
              AND EXISTS (SELECT 1 FROM community_post p WHERE p.id = :postId AND p.deleted_at IS NULL)""")
        .param("postId", postId).param("memberId", memberId)
        .update() > 0;
  }

  /** 내보낸 기록의 id를 준다 */
  public long recordRemoval(UUID postId, UUID memberId) {
    return jdbcClient.sql("INSERT INTO gathering_removal (post_id, member_id) VALUES (:postId, :memberId) RETURNING id")
        .param("postId", postId).param("memberId", memberId)
        .query(Long.class).single();
  }

  // 탈퇴한 학생은 다시 들어올 수 없고, 글쓴이가 차단한 학생에게는 글이 보이지 않아 뺀다
  public List<Removal> findRemovals(UUID postId, UUID authorId) {
    return jdbcClient.sql("""
            SELECT t.id, t.member_id, t.created_at, m.student_id, m.major, m.name, m.avatar, m.photo_url
            FROM gathering_removal t JOIN member m ON m.id = t.member_id
            WHERE t.post_id = :postId AND t.restored_at IS NULL
              AND NOT EXISTS (SELECT 1 FROM community_block k WHERE k.member_id = :authorId AND k.blocked_member_id = t.member_id AND NOT k.anonymous)
            ORDER BY t.id DESC""")
        .param("postId", postId).param("authorId", authorId)
        .query((rs, row) -> new Removal(rs.getLong("id"), rs.getObject("member_id", UUID.class),
            AuthorDisplay.PARTIAL.label(rs.getString("student_id"), rs.getString("major"), rs.getString("name"), null),
            Avatar.valueOf(rs.getString("avatar")), rs.getString("photo_url"), rs.getTimestamp("created_at").toInstant()))
        .list();
  }

  public void restore(long removalId) {
    jdbcClient.sql("UPDATE gathering_removal SET restored_at = now() WHERE id = :id").param("id", removalId).update();
  }

  /** 내보낸 때를 모두 준다. 다시 풀었거나 내보낸 학생이 탈퇴해도 남아 있다 */
  public List<Instant> findRemovalTimes(UUID postId) {
    return jdbcClient.sql("SELECT created_at FROM gathering_removal WHERE post_id = :postId").param("postId", postId)
        .query((rs, row) -> rs.getTimestamp("created_at").toInstant()).list();
  }

  public void select(Collection<UUID> participantIds) {
    jdbcClient.sql("UPDATE gathering_participant SET selected = TRUE WHERE id IN (:ids)").param("ids", participantIds).update();
  }

  public List<Participant> findParticipants(UUID postId, UUID viewerId) {
    return jdbcClient.sql("""
            SELECT a.*, m.student_id, m.major, m.name, m.avatar, m.photo_url,
              coalesce(m.introduction ->> 'published' = 'true', FALSE) AND NOT m.profile_hidden AS profile_open,
              EXISTS (SELECT 1 FROM community_block k WHERE k.member_id = :viewerId AND k.blocked_member_id = a.member_id AND NOT k.anonymous) AS blocked
            FROM gathering_participant a JOIN member m ON m.id = a.member_id WHERE a.post_id = :postId ORDER BY a.created_at, a.id""")
        .param("postId", postId).param("viewerId", viewerId)
        .query((rs, row) -> new Participant(rs.getObject("id", UUID.class), rs.getObject("member_id", UUID.class),
            AuthorDisplay.PARTIAL.label(rs.getString("student_id"), rs.getString("major"), rs.getString("name"), null),
            Avatar.valueOf(rs.getString("avatar")), rs.getString("photo_url"), rs.getObject("role_id", UUID.class), rs.getString("message"), rs.getBoolean("selected"),
            rs.getTimestamp("created_at").toInstant(), rs.getBoolean("profile_open"), rs.getBoolean("blocked")))
        .list();
  }

  // 지운 글은 빠진다
  public Map<UUID, GatherType> findTypes(Collection<UUID> postIds) {
    return jdbcClient.sql("SELECT g.post_id, g.type" + FROM + "WHERE g.post_id IN (:postIds) AND p.deleted_at IS NULL")
        .param("postIds", postIds)
        .query((rs, row) -> Map.entry(rs.getObject("post_id", UUID.class), GatherType.valueOf(rs.getString("type")))).list().stream()
        .collect(Collectors.toMap(Map.Entry::getKey, Map.Entry::getValue));
  }

  public Optional<UUID> findAuthorId(UUID postId) {
    return jdbcClient.sql("SELECT member_id FROM community_post WHERE id = :postId AND deleted_at IS NULL")
        .param("postId", postId)
        .query(UUID.class).optional();
  }

  /** until 전에 만나고 함께하는 학생이 있는 글을 알린 것으로 표시하고 준다. 서버가 둘이어도 한 번만 준다 */
  public List<Reminder> takeReminders(Instant until) {
    return jdbcClient.sql("""
            UPDATE gathering g SET reminded_at = now() FROM community_post p
            WHERE p.id = g.post_id AND g.type IN (:types) AND g.reminded_at IS NULL AND g.deadline > now() AND g.deadline <= :until
              AND NOT p.hidden AND p.deleted_at IS NULL
              AND EXISTS (SELECT 1 FROM gathering_participant a WHERE a.post_id = g.post_id AND a.selected)
            RETURNING g.post_id, g.type, p.title, g.place, g.deadline, array_append(ARRAY(
              SELECT a.member_id FROM gathering_participant a WHERE a.post_id = g.post_id AND a.selected), p.member_id) AS member_ids""")
        .param("types", Arrays.stream(GatherType.values()).filter(GatherType::isMeeting).map(GatherType::name).toList())
        .param("until", Timestamp.from(until))
        .query((rs, row) -> new Reminder(rs.getObject("post_id", UUID.class), GatherType.valueOf(rs.getString("type")), rs.getString("title"),
            rs.getString("place"), rs.getTimestamp("deadline").toInstant(), List.of((UUID[]) rs.getArray("member_ids").getArray())))
        .list();
  }

  private static Detail toDetail(ResultSet rs) throws SQLException {
    return new Detail(toSummary(rs), rs.getString("content"), rs.getObject("member_id", UUID.class),
        AuthorDisplay.valueOf(rs.getString("author_display")), Avatar.valueOf(rs.getString("avatar")), rs.getString("photo_url"));
  }

  static GatherSummaryResponse toSummary(ResultSet rs) throws SQLException {
    String author = AuthorDisplay.valueOf(rs.getString("author_display"))
        .label(rs.getString("student_id"), rs.getString("major"), rs.getString("member_name"), null);
    Boolean mySelected = rs.getObject("my_selected", Boolean.class);
    return new GatherSummaryResponse(rs.getObject("post_id", UUID.class), GatherType.valueOf(rs.getString("type")), rs.getString("title"), author,
        rs.getTimestamp("created_at").toInstant(), rs.getBoolean("approval"), rs.getInt("capacity"), rs.getInt("participant_count"),
        rs.getInt("applicant_count"), rs.getTimestamp("deadline").toInstant(), rs.getString("place"), rs.getTimestamp("closed_at") != null,
        rs.getBoolean("closed"), rs.getBoolean("mine"), Boolean.TRUE.equals(mySelected), Boolean.FALSE.equals(mySelected),
        rs.getBoolean("removed"), rs.getString("departure"), rs.getString("destination"), rs.getObject("fare", Integer.class), rs.getString("course_name"),
        rs.getString("section"), rs.getBoolean("section_only"), List.of());
  }
}
