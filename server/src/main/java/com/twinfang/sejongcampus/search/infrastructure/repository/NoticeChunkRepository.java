package com.twinfang.sejongcampus.search.infrastructure.repository;

import com.twinfang.sejongcampus.member.core.Interest;
import com.twinfang.sejongcampus.notice.core.ApplyPeriod;
import com.twinfang.sejongcampus.notice.core.ExternalSources;
import com.twinfang.sejongcampus.search.application.dto.request.NoticeChunkRequest;
import com.twinfang.sejongcampus.search.application.dto.response.UnembeddedNoticeResponse;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.Arrays;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

// vector 타입은 JPA 기본 매핑이 없어 SQL로 직접 다룬다
@Repository
@RequiredArgsConstructor
public class NoticeChunkRepository {

  private final JdbcClient jdbcClient;

  public record MatchedChunk(UUID noticeId, String title, String url, Interest category, String department,
      LocalDate publishedAt, LocalDate applyStart, LocalDate applyEnd, String applyEndTime, String content) {
  }

  // 임베딩한 뒤에 내용이 바뀐 공지도 다시 대상이 된다
  public List<UnembeddedNoticeResponse> findUnembedded(int limit) {
    return jdbcClient.sql("""
            SELECT n.id, n.title, n.content FROM notice n
            WHERE NOT EXISTS (SELECT 1 FROM notice_chunk c WHERE c.notice_id = n.id AND c.created_at >= n.updated_at)
            ORDER BY n.published_at DESC LIMIT :limit""")
        .param("limit", limit)
        .query(UnembeddedNoticeResponse.class)
        .list();
  }

  public void replaceChunks(UUID noticeId, List<NoticeChunkRequest> chunks) {
    jdbcClient.sql("DELETE FROM notice_chunk WHERE notice_id = :noticeId").param("noticeId", noticeId).update();
    for (int index = 0; index < chunks.size(); index++) {
      jdbcClient.sql("""
              INSERT INTO notice_chunk (notice_id, chunk_index, content, embedding)
              VALUES (:noticeId, :index, :content, CAST(:embedding AS vector))""")
          .param("noticeId", noticeId)
          .param("index", index)
          .param("content", chunks.get(index).content())
          .param("embedding", Arrays.toString(chunks.get(index).embedding()))
          .update();
    }
  }

  public void deleteAll() {
    jdbcClient.sql("DELETE FROM notice_chunk").update();
  }

  // "이번 주 마감"은 뜻이 아니라 날짜라 임베딩으로 찾을 수 없어 신청 마감일로 고른다. 여러 건을 넘기므로 본문은 앞부분만 준다.
  // 끝나는 날을 정하지 않은 질문은 지금 신청할 수 있는 공지를 찾는 것이라 아직 시작하지 않은 공지를 뺀다
  // 오늘부터 찾으면 시각이 지난 공지를 빼고, 지난 날부터 찾으면 이미 끝난 공지도 찾는 것이라 넣는다
  // 학교 밖 글이 많아 학교 공지를 먼저 채운다. 원문이 사라진 공지는 출처를 열어 확인할 수 없어 어느 질문에도 넣지 않는다
  public List<MatchedChunk> findByDeadline(LocalDate from, LocalDate to, Interest category, LocalDateTime now, int limit) {
    LocalDate today = now.toLocalDate();
    return jdbcClient.sql("""
            SELECT id AS notice_id, title, url, category, department, published_at, apply_start, apply_end, apply_end_time,
              left(content, 300) AS content
            FROM notice
            WHERE (apply_end, COALESCE(apply_end_time, '24:00')) >= (:from, :fromMinute)
              AND (CAST(:to AS date) IS NULL OR apply_end <= CAST(:to AS date))
              AND (apply_start IS NULL OR apply_start <= COALESCE(CAST(:to AS date), :today))
              AND (CAST(:category AS varchar) IS NULL OR category = CAST(:category AS varchar))
              AND source_gone_at IS NULL
            ORDER BY source IN (:externalSources), apply_end, published_at DESC LIMIT :limit""")
        .param("externalSources", ExternalSources.NAMES)
        .param("from", from)
        .param("fromMinute", from.equals(today) ? ApplyPeriod.minuteOf(now) : "00:00")
        .param("to", to)
        .param("category", category == null ? null : category.name())
        .param("today", today)
        .param("limit", limit)
        .query(MatchedChunk.class)
        .list();
  }

  // 한쪽이 결과를 다 차지하지 않게 학교 공지 전체, 신청할 수 있는 학교 공지, 신청할 수 있는 학교 밖 글에서 같은 수만큼 따로 찾는다
  public List<MatchedChunk> findNearest(float[] question, LocalDateTime now, int limit) {
    return jdbcClient.sql("""
            WITH scored AS (
              SELECT c.id, c.notice_id, c.content, c.embedding <=> CAST(:question AS vector) AS distance, n.apply_end, n.apply_end_time,
                n.source IN (:externalSources) AS is_external
              FROM notice_chunk c JOIN notice n ON n.id = c.notice_id
              WHERE n.source_gone_at IS NULL
            ), nearest AS (
              (SELECT * FROM scored WHERE NOT is_external ORDER BY distance LIMIT :limit)
              UNION
              (SELECT * FROM scored WHERE NOT is_external AND (apply_end, COALESCE(apply_end_time, '24:00')) >= (:today, :minute)
                ORDER BY distance LIMIT :limit)
              UNION
              (SELECT * FROM scored WHERE is_external AND (apply_end IS NULL OR apply_end >= :today) ORDER BY distance LIMIT :limit)
            )
            SELECT n.id AS notice_id, n.title, n.url, n.category, n.department, n.published_at, n.apply_start, n.apply_end, n.apply_end_time,
              nearest.content
            FROM nearest JOIN notice n ON n.id = nearest.notice_id
            ORDER BY nearest.distance""")
        .param("question", Arrays.toString(question))
        .param("externalSources", ExternalSources.NAMES)
        .param("today", now.toLocalDate())
        .param("minute", ApplyPeriod.minuteOf(now))
        .param("limit", limit)
        .query(MatchedChunk.class)
        .list();
  }

  // 학기마다 올라오는 공지는 글이 거의 같아 지난 학기 것이 더 가깝게 나올 수 있다. 숫자와 기호만 다른 제목 가운데 가장 새 공지를 찾는다
  public List<MatchedChunk> findNewestVersions(Collection<UUID> noticeIds, float[] question) {
    return jdbcClient.sql("""
            WITH found AS (
              SELECT DISTINCT source, regexp_replace(title, '[^가-힣A-Za-z]', '', 'g') AS letters FROM notice WHERE id IN (:ids)
            ), newest AS (
              SELECT DISTINCT ON (n.source, f.letters) n.*
              FROM found f JOIN notice n ON n.source = f.source AND regexp_replace(n.title, '[^가-힣A-Za-z]', '', 'g') = f.letters
              WHERE f.letters <> '' AND n.source_gone_at IS NULL
              ORDER BY n.source, f.letters, n.published_at DESC
            )
            SELECT n.id AS notice_id, n.title, n.url, n.category, n.department, n.published_at, n.apply_start, n.apply_end, n.apply_end_time,
              c.content
            FROM newest n CROSS JOIN LATERAL (
              SELECT content FROM notice_chunk WHERE notice_id = n.id ORDER BY embedding <=> CAST(:question AS vector) LIMIT 2
            ) c
            WHERE n.id NOT IN (:ids)""")
        .param("ids", noticeIds)
        .param("question", Arrays.toString(question))
        .query(MatchedChunk.class)
        .list();
  }

  // 이 공지와 뜻이 가까운 공지를 가까운 순서로 찾는다. 조각마다 제목이 함께 임베딩돼 있어 첫 조각끼리만 견준다.
  // 마감되거나 오래된 공지가 대부분이라 거리를 재기 전에 뺀다. 나머지 목록 조건은 부르는 쪽에서 건다
  public List<UUID> findNearNoticeIds(UUID noticeId, LocalDate today, LocalDate undatedSince, double maxDistance) {
    return jdbcClient.sql("""
            SELECT c.notice_id
            FROM notice_chunk base
            JOIN notice n ON n.id <> base.notice_id AND n.source_gone_at IS NULL
              AND (n.apply_end >= :today OR n.apply_end IS NULL AND n.published_at >= :undatedSince)
            JOIN notice_chunk c ON c.notice_id = n.id AND c.chunk_index = 0
            WHERE base.notice_id = :noticeId AND base.chunk_index = 0
              AND c.embedding <=> base.embedding <= :maxDistance
            ORDER BY c.embedding <=> base.embedding, c.notice_id""")
        .param("noticeId", noticeId)
        .param("today", today)
        .param("undatedSince", undatedSince)
        .param("maxDistance", maxDistance)
        .query(UUID.class)
        .list();
  }
}
