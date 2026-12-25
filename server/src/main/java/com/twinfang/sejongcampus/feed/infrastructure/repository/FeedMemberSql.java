package com.twinfang.sejongcampus.feed.infrastructure.repository;

import com.twinfang.sejongcampus.feed.application.dto.response.FeedMemberResponse;
import com.twinfang.sejongcampus.member.core.AdmissionYear;
import com.twinfang.sejongcampus.member.core.Avatar;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.UUID;

/** 올린 회원 m을 읽는다 */
final class FeedMemberSql {

  static final String COLUMNS = " m.id AS author_id, m.name AS author_name, m.student_id AS author_student_id, m.major AS author_major, m.avatar AS author_avatar ";

  private FeedMemberSql() {
  }

  static FeedMemberResponse read(ResultSet rs) throws SQLException {
    return new FeedMemberResponse(rs.getObject("author_id", UUID.class), rs.getString("author_name"),
        AdmissionYear.of(rs.getString("author_student_id")), rs.getString("author_major"), Avatar.valueOf(rs.getString("author_avatar")));
  }
}
