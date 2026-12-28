package com.twinfang.sejongcampus.market.infrastructure.repository;

import com.twinfang.sejongcampus.common.core.SearchQuery;
import com.twinfang.sejongcampus.common.infrastructure.repository.SearchSql;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.community.infrastructure.repository.CommunityVisibility;
import com.twinfang.sejongcampus.community.infrastructure.repository.SimilarPostSql;
import com.twinfang.sejongcampus.market.application.dto.request.MarketItemRequest;
import com.twinfang.sejongcampus.market.application.dto.response.MarketItemSummaryResponse;
import com.twinfang.sejongcampus.market.application.dto.response.MarketParticipantResponse;
import com.twinfang.sejongcampus.market.core.BookCondition;
import com.twinfang.sejongcampus.market.core.ItemCategory;
import com.twinfang.sejongcampus.market.core.MarketType;
import com.twinfang.sejongcampus.market.core.SaleStatus;
import com.twinfang.sejongcampus.member.core.Avatar;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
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
public class MarketItemRepository {

  // 이 게시판은 마이그레이션이 만든다
  public static final UUID BOARD_ID = UUID.fromString("5e1f0a3c-7b24-4c1d-9a60-181000000001");

  // 같이 먹기는 같이 하기로 옮겼고(#987), 되돌릴 수 있게 원래 줄만 남아 있다
  static final String FROM = " FROM market_item i JOIN community_post p ON p.id = i.post_id AND i.type <> 'MEAL' JOIN member m ON m.id = p.member_id ";
  // 책은 거래가 끝났을 때만 마감이다. 스케줄러 없이 읽을 때 계산한다
  static final String CLOSED = """
      (i.status = 'SOLD' OR coalesce(i.deadline <= now(), FALSE)
        OR coalesce((SELECT count(*) FROM market_participant a WHERE a.post_id = i.post_id) + 1 >= i.capacity, FALSE)
        OR EXISTS (SELECT 1 FROM market_participant a WHERE a.post_id = i.post_id AND a.selected))""";
  // 예시 글 24개로 잰 값(#1159). 글끼리는 검색어와 글보다 가깝게 나와서, 0.5를 넘으면 상관없는 물건이 더 많다
  private static final double MAX_ITEM_DISTANCE = 0.5;
  static final String NEWEST = "p.created_at DESC, p.id";
  // SQL에 :viewerId가 있어야 한다. 관리자는 읽는 학생이 없어 null을 넣는다
  static final String COLUMNS = """
      SELECT i.*, p.title, p.content, p.member_id, p.author_display, p.created_at, m.student_id, m.major, m.name AS member_name, m.avatar,
        CASE WHEN p.author_display <> 'ANONYMOUS' THEN m.photo_url END AS photo_url,
        (SELECT count(*) FROM community_comment c WHERE c.post_id = p.id AND """ + CommunityVisibility.COMMENT + """
      ) AS comment_count,
        (SELECT count(*) FROM market_participant a WHERE a.post_id = i.post_id) + CASE WHEN i.capacity IS NULL THEN 0 ELSE 1 END AS participant_count,
        (SELECT a.selected FROM market_participant a WHERE a.post_id = i.post_id AND a.member_id = :viewerId) AS my_selected,
        (SELECT count(*) FROM community_post_like l WHERE l.post_id = p.id) AS like_count,
        EXISTS (SELECT 1 FROM community_post_like l WHERE l.post_id = p.id AND l.member_id = :viewerId) AS liked,
        (SELECT count(*) FROM chat_room r WHERE r.kind IN ('MARKET_DIRECT', 'MARKET_GROUP') AND r.target_id = p.id
          AND EXISTS (SELECT 1 FROM chat_message s WHERE s.room_id = r.id AND s.type = 'MESSAGE')) AS chat_count,
      """ + CLOSED + " AS closed";
  private static final String SELECT = COLUMNS + FROM;

  private final JdbcClient jdbcClient;

  public record Detail(MarketItemSummaryResponse item, String content, boolean mine, UUID authorId, AuthorDisplay authorDisplay,
      Avatar authorAvatar, String authorPhotoUrl) {
  }

  /** 참여하거나 지원한 학생. id는 회원이 아니라 참여의 것이다 */
  public record Applicant(UUID id, UUID memberId, boolean selected) {
  }

  // category와 query가 비어 있으면 거르지 않는다. onSaleOnly면 마감된 글을 뺀다
  public Page<MarketItemSummaryResponse> findItems(List<MarketType> types, ItemCategory category, SearchQuery query, boolean onSaleOnly,
      UUID viewerId, Pageable pageable) {
    return find(condition(SearchSql.matches("p.title", "i.course")), filters(types, category, query, onSaleOnly), viewerId, pageable,
        NEWEST);
  }

  // 검색어가 글자로 든 글은 findItems가 찾으므로 뺀다. 나머지 조건은 findItems와 같다
  public List<MarketItemSummaryResponse> findSimilar(List<MarketType> types, ItemCategory category, SearchQuery query, boolean onSaleOnly,
      float[] embedding, UUID viewerId) {
    return jdbcClient.sql(SELECT + SimilarPostSql.JOIN + "WHERE " + condition(" NOT" + SearchSql.matches("p.title", "i.course"))
            + " AND" + SimilarPostSql.CONDITION + "AND " + CommunityVisibility.POST + SimilarPostSql.NEAREST)
        .params(filters(types, category, query, onSaleOnly))
        .param("embedding", Arrays.toString(embedding)).param("viewerId", viewerId)
        .query((rs, row) -> toSummary(rs)).list();
  }

  /** 글 보기 아래에 보일 비슷한 글. 종류와 분류가 같은 글이 먼저다. 검색어 대신 이 글의 임베딩으로 찾고, 아직 임베딩하지 않은 글이면 비어 있다 */
  public List<MarketItemSummaryResponse> findSimilarTo(UUID postId, UUID viewerId) {
    return jdbcClient.sql(SELECT + SimilarPostSql.JOIN + """
            JOIN community_post_embedding o ON o.post_id = :postId
            JOIN market_item base ON base.post_id = o.post_id
            WHERE i.post_id <> :postId AND NOT """ + CLOSED + " AND " + CommunityVisibility.POST + """
             AND e.embedding <=> o.embedding <= :maxDistance
            ORDER BY i.type = base.type DESC, i.category IS NOT DISTINCT FROM base.category DESC, e.embedding <=> o.embedding, p.id LIMIT 6""")
        .param("postId", postId).param("viewerId", viewerId).param("maxDistance", MAX_ITEM_DISTANCE)
        .query((rs, row) -> toSummary(rs)).list();
  }

  private static Map<String, Object> filters(List<MarketType> types, ItemCategory category, SearchQuery query, boolean onSaleOnly) {
    Map<String, Object> params = new HashMap<>();
    params.put("types", types.stream().map(MarketType::name).toList());
    params.put("category", nameOf(category));
    params.put("patterns", query.patternArray());
    params.put("onSaleOnly", onSaleOnly);
    return params;
  }

  private static String condition(String match) {
    return """
        i.type IN (:types) AND (CAST(:category AS text) IS NULL OR i.category = :category)
          AND """ + match + """
          AND (NOT :onSaleOnly OR NOT """ + CLOSED + ")";
  }

  public Page<MarketItemSummaryResponse> findMine(UUID memberId, Pageable pageable) {
    return find("p.member_id = :viewerId", Map.of(), memberId, pageable, NEWEST);
  }

  public Page<MarketItemSummaryResponse> findJoined(UUID memberId, Pageable pageable) {
    return find("i.post_id IN (SELECT a.post_id FROM market_participant a WHERE a.member_id = :viewerId)", Map.of(), memberId, pageable, NEWEST);
  }

  // 관심은 최근에 누른 것부터 준다
  public Page<MarketItemSummaryResponse> findLiked(UUID memberId, Pageable pageable) {
    return find("i.post_id IN (SELECT l.post_id FROM community_post_like l WHERE l.member_id = :viewerId)", Map.of(), memberId, pageable,
        "(SELECT l.created_at FROM community_post_like l WHERE l.post_id = p.id AND l.member_id = :viewerId) DESC, p.id");
  }

  private Page<MarketItemSummaryResponse> find(String condition, Map<String, ?> params, UUID viewerId, Pageable pageable, String order) {
    String where = " WHERE " + condition + " AND " + CommunityVisibility.POST;
    List<MarketItemSummaryResponse> items = jdbcClient.sql(SELECT + where + " ORDER BY " + order + " LIMIT :limit OFFSET :offset")
        .params(params).param("viewerId", viewerId)
        .param("limit", pageable.getPageSize()).param("offset", pageable.getOffset())
        .query((rs, row) -> toSummary(rs)).list();
    long total = jdbcClient.sql("SELECT count(*)" + FROM + where)
        .params(params).param("viewerId", viewerId)
        .query(Long.class).single();
    return new PageImpl<>(items, pageable, total);
  }

  public Optional<Detail> findItem(UUID postId, UUID viewerId) {
    return jdbcClient.sql(SELECT + "WHERE i.post_id = :postId AND " + CommunityVisibility.POST)
        .param("postId", postId).param("viewerId", viewerId)
        .query((rs, row) -> new Detail(toSummary(rs), rs.getString("content"), viewerId.equals(rs.getObject("member_id", UUID.class)),
            rs.getObject("member_id", UUID.class), AuthorDisplay.valueOf(rs.getString("author_display")),
            Avatar.valueOf(rs.getString("avatar")), rs.getString("photo_url")))
        .optional();
  }

  public void create(UUID postId, MarketItemRequest request) {
    jdbcClient.sql("""
            INSERT INTO market_item (post_id, type, category, course, price, condition, brand_new, place, link_url, capacity, deadline, status)
            VALUES (:postId, :type, :category, :course, :price, :condition, coalesce(:brandNew, FALSE), :place, :linkUrl, :capacity, :deadline, 'ON_SALE')""")
        .params(values(postId, request))
        .param("type", (request.type() == null ? MarketType.USED_GOODS : request.type()).name())
        .param("category", nameOf(request.type() == null ? ItemCategory.BOOK : request.category()))
        .update();
  }

  // 먼저 설치한 앱은 분류와 새 제품을 모르고 보내지 않는다. 고른 상태가 어긋나지 않으면 있던 값을 둔다
  public void update(UUID postId, MarketItemRequest request) {
    jdbcClient.sql("""
            UPDATE market_item SET category = coalesce(:category, category), course = :course, price = :price, condition = :condition,
              brand_new = coalesce(:brandNew, brand_new AND :condition = 'LIKE_NEW'), place = :place, link_url = :linkUrl,
              capacity = :capacity, deadline = :deadline
            WHERE post_id = :postId""")
        .params(values(postId, request))
        .param("category", nameOf(request.category()))
        .update();
  }

  private Map<String, Object> values(UUID postId, MarketItemRequest request) {
    Map<String, Object> values = new HashMap<>();
    values.put("postId", postId);
    values.put("course", request.course());
    values.put("price", request.price());
    values.put("condition", request.condition().name());
    values.put("brandNew", request.brandNew());
    values.put("place", request.place().strip());
    values.put("linkUrl", request.linkUrl());
    values.put("capacity", request.capacity());
    values.put("deadline", request.deadline() == null ? null : Timestamp.from(request.deadline()));
    return values;
  }

  public void updateStatus(UUID postId, SaleStatus status) {
    jdbcClient.sql("UPDATE market_item SET status = :status WHERE post_id = :postId")
        .param("postId", postId).param("status", status.name())
        .update();
  }

  // 트랜잭션이 끝날 때까지 다른 학생의 참여가 기다린다
  public void lock(UUID postId) {
    jdbcClient.sql("SELECT post_id FROM market_item WHERE post_id = :postId FOR UPDATE")
        .param("postId", postId)
        .query(UUID.class).optional();
  }

  public void join(UUID postId, UUID memberId) {
    jdbcClient.sql("INSERT INTO market_participant (post_id, member_id) VALUES (:postId, :memberId)")
        .param("postId", postId).param("memberId", memberId)
        .update();
  }

  // 참여하지 않은 학생이거나 지운 글이면 false다
  public boolean leave(UUID postId, UUID memberId) {
    return jdbcClient.sql("""
            DELETE FROM market_participant WHERE post_id = :postId AND member_id = :memberId
              AND EXISTS (SELECT 1 FROM community_post p JOIN market_item i ON i.post_id = p.id
                WHERE p.id = :postId AND p.deleted_at IS NULL AND i.type <> 'MEAL')""")
        .param("postId", postId).param("memberId", memberId)
        .update() > 0;
  }

  // 지운 글은 빠진다
  public Map<UUID, MarketType> findTypes(Collection<UUID> postIds) {
    return jdbcClient.sql("SELECT i.post_id, i.type FROM market_item i JOIN community_post p ON p.id = i.post_id WHERE i.post_id IN (:postIds) AND p.deleted_at IS NULL")
        .param("postIds", postIds)
        .query((rs, row) -> Map.entry(rs.getObject("post_id", UUID.class), MarketType.valueOf(rs.getString("type")))).list().stream()
        .collect(Collectors.toMap(Map.Entry::getKey, Map.Entry::getValue));
  }

  public Optional<UUID> findAuthorId(UUID postId) {
    return jdbcClient.sql("SELECT member_id FROM community_post WHERE id = :postId AND deleted_at IS NULL")
        .param("postId", postId)
        .query(UUID.class).optional();
  }

  public List<Applicant> findApplicants(UUID postId) {
    return jdbcClient.sql("SELECT id, member_id, selected FROM market_participant WHERE post_id = :postId")
        .param("postId", postId)
        .query(Applicant.class).list();
  }

  public void select(UUID postId, UUID participantId) {
    jdbcClient.sql("UPDATE market_participant SET selected = (id = :participantId) WHERE post_id = :postId")
        .param("postId", postId).param("participantId", participantId)
        .update();
  }

  public List<MarketParticipantResponse> findParticipants(UUID postId) {
    return jdbcClient.sql("""
            SELECT a.id, a.selected, a.created_at, m.student_id, m.major, m.name, m.avatar, m.photo_url
            FROM market_participant a JOIN member m ON m.id = a.member_id WHERE a.post_id = :postId ORDER BY a.created_at, a.id""")
        .param("postId", postId)
        .query((rs, row) -> new MarketParticipantResponse(rs.getObject("id", UUID.class),
            AuthorDisplay.PARTIAL.label(rs.getString("student_id"), rs.getString("major"), rs.getString("name"), null),
            Avatar.valueOf(rs.getString("avatar")), rs.getString("photo_url"), rs.getBoolean("selected"), rs.getTimestamp("created_at").toInstant()))
        .list();
  }

  private static String nameOf(ItemCategory category) {
    return category == null ? null : category.name();
  }

  static MarketItemSummaryResponse toSummary(ResultSet rs) throws SQLException {
    String author = AuthorDisplay.valueOf(rs.getString("author_display"))
        .label(rs.getString("student_id"), rs.getString("major"), rs.getString("member_name"), null);
    String category = rs.getString("category");
    Timestamp deadline = rs.getTimestamp("deadline");
    Boolean mySelected = rs.getObject("my_selected", Boolean.class);
    return new MarketItemSummaryResponse(rs.getObject("post_id", UUID.class), rs.getString("title"), rs.getString("course"),
        rs.getInt("price"), BookCondition.valueOf(rs.getString("condition")), rs.getString("place"),
        SaleStatus.valueOf(rs.getString("status")), author, rs.getInt("comment_count"), rs.getTimestamp("created_at").toInstant(), null,
        MarketType.valueOf(rs.getString("type")), category == null ? null : ItemCategory.valueOf(category), rs.getBoolean("brand_new"),
        rs.getString("link_url"), rs.getObject("capacity", Integer.class), rs.getInt("participant_count"),
        deadline == null ? null : deadline.toInstant(), rs.getBoolean("closed"), mySelected != null, Boolean.TRUE.equals(mySelected),
        rs.getInt("like_count"), rs.getBoolean("liked"), rs.getInt("chat_count"));
  }
}
