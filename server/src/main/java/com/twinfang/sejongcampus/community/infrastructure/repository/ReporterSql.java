package com.twinfang.sejongcampus.community.infrastructure.repository;

import com.twinfang.sejongcampus.community.application.dto.response.Reporter;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.UUID;

/** 신고 t를 한 회원. 모든 신고가 함께 쓴다 */
public final class ReporterSql {

  public static final String COLUMNS = " reporter.id AS reporter_id, reporter.student_id AS reporter_student_id, reporter.name AS reporter_name ";
  public static final String JOIN = " LEFT JOIN member reporter ON reporter.id = t.member_id ";

  private ReporterSql() {
  }

  public static Reporter read(ResultSet rs) throws SQLException {
    UUID id = rs.getObject("reporter_id", UUID.class);
    return id == null ? null : new Reporter(id, rs.getString("reporter_student_id"), rs.getString("reporter_name"));
  }
}
