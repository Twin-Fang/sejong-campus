package com.twinfang.sejongcampus.coursealias.infrastructure.repository;

import com.twinfang.sejongcampus.common.infrastructure.repository.SearchSql;
import com.twinfang.sejongcampus.coursealias.application.dto.response.CourseAliasResponse;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.List;
import java.util.Set;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageImpl;
import org.springframework.data.domain.Pageable;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

@Repository
@RequiredArgsConstructor
public class CourseAliasRepository {

  private static final String SELECT = "SELECT course_name, aliases, edited, updated_at FROM course_alias ";

  private final JdbcClient jdbcClient;

  public List<CourseAliasResponse> findAllWithAlias() {
    return jdbcClient.sql(SELECT + "WHERE cardinality(aliases) > 0 ORDER BY course_name").query((rs, row) -> toResponse(rs)).list();
  }

  public Page<CourseAliasResponse> search(String[] patterns, Pageable pageable) {
    String where = "WHERE" + SearchSql.matches("course_name", "array_to_string(aliases, '|')");
    List<CourseAliasResponse> found = jdbcClient.sql(SELECT + where + "ORDER BY course_name LIMIT :limit OFFSET :offset")
        .param("patterns", patterns)
        .param("limit", pageable.getPageSize())
        .param("offset", pageable.getOffset())
        .query((rs, row) -> toResponse(rs))
        .list();
    long total = jdbcClient.sql("SELECT count(*) FROM course_alias " + where).param("patterns", patterns).query(Long.class).single();
    return new PageImpl<>(found, pageable, total);
  }

  public Set<String> findCourseNames() {
    return jdbcClient.sql("SELECT course_name FROM course_alias").query(String.class).set();
  }

  // 묻는 사이에 관리자가 고친 과목은 그대로 둔다
  public void insertGenerated(String courseName, List<String> aliases) {
    jdbcClient.sql("INSERT INTO course_alias (course_name, aliases) VALUES (:courseName, CAST(:aliases AS text[])) ON CONFLICT DO NOTHING")
        .param("courseName", courseName)
        .param("aliases", aliases.toArray(String[]::new))
        .update();
  }

  public boolean update(String courseName, List<String> aliases) {
    return jdbcClient.sql("""
            UPDATE course_alias SET aliases = CAST(:aliases AS text[]), edited = TRUE, updated_at = now()
            WHERE course_name = :courseName""")
        .param("courseName", courseName)
        .param("aliases", aliases.toArray(String[]::new))
        .update() == 1;
  }

  private CourseAliasResponse toResponse(ResultSet rs) throws SQLException {
    return new CourseAliasResponse(rs.getString("course_name"), List.of((String[]) rs.getArray("aliases").getArray()),
        rs.getBoolean("edited"), rs.getTimestamp("updated_at").toInstant());
  }
}
