package com.twinfang.sejongcampus.banner.infrastructure.repository;

import com.twinfang.sejongcampus.banner.application.dto.request.BannerRequest;
import com.twinfang.sejongcampus.banner.core.BannerArt;
import com.twinfang.sejongcampus.banner.core.BannerPlace;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Timestamp;
import java.time.Instant;
import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import java.util.stream.Stream;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class BannerRepository {

  private static final String RUNNING = """
      taken_down_at IS NULL AND (now() AT TIME ZONE 'Asia/Seoul')::date BETWEEN starts_on AND ends_on""";

  private final JdbcClient jdbcClient;

  public record BannerRow(UUID id, String smallText, String title, BannerArt art, String url, List<BannerPlace> places, LocalDate startsOn,
      LocalDate endsOn, Instant takenDownAt, long impressionCount, long clickCount) {
  }

  /** 그 자리에 지금 보일 배너. 나중에 올린 것이 먼저다 */
  public List<BannerRow> findRunning(BannerPlace place) {
    return jdbcClient.sql("SELECT * FROM banner WHERE :place = ANY(places) AND " + RUNNING + " ORDER BY created_at DESC, id")
        .param("place", place.name())
        .query(this::toRow).list();
  }

  public List<BannerRow> findAll() {
    return jdbcClient.sql("SELECT * FROM banner ORDER BY created_at DESC, id").query(this::toRow).list();
  }

  public UUID create(BannerRequest request, String createdBy) {
    return jdbcClient.sql("""
            INSERT INTO banner (small_text, title, art, url, places, starts_on, ends_on, created_by)
            VALUES (:smallText, :title, :art, :url, :places, :startsOn, :endsOn, :createdBy) RETURNING id""")
        .param("smallText", request.smallText().strip()).param("title", request.title().strip()).param("art", request.art().name())
        .param("url", request.url()).param("places", request.places().stream().sorted().map(BannerPlace::name).toArray(String[]::new))
        .param("startsOn", request.startsOn()).param("endsOn", request.endsOn()).param("createdBy", createdBy)
        .query(UUID.class).single();
  }

  /** 내린 배너의 제목. 이미 내렸거나 없으면 비어 있다 */
  public Optional<String> takeDown(UUID id) {
    return jdbcClient.sql("UPDATE banner SET taken_down_at = now() WHERE id = :id AND taken_down_at IS NULL RETURNING title").param("id", id)
        .query(String.class).optional();
  }

  /** 보이고 있는 배너만 센다 */
  public void addImpression(UUID id) {
    jdbcClient.sql("UPDATE banner SET impression_count = impression_count + 1 WHERE id = :id AND " + RUNNING).param("id", id).update();
  }

  public void addClick(UUID id) {
    jdbcClient.sql("UPDATE banner SET click_count = click_count + 1 WHERE id = :id AND " + RUNNING).param("id", id).update();
  }

  private BannerRow toRow(ResultSet row, int index) throws SQLException {
    Timestamp takenDownAt = row.getTimestamp("taken_down_at");
    return new BannerRow(row.getObject("id", UUID.class), row.getString("small_text"), row.getString("title"),
        BannerArt.valueOf(row.getString("art")), row.getString("url"),
        Stream.of((String[]) row.getArray("places").getArray()).map(BannerPlace::valueOf).toList(),
        row.getObject("starts_on", LocalDate.class), row.getObject("ends_on", LocalDate.class),
        takenDownAt == null ? null : takenDownAt.toInstant(), row.getLong("impression_count"), row.getLong("click_count"));
  }
}
