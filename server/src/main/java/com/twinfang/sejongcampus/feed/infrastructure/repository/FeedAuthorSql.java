package com.twinfang.sejongcampus.feed.infrastructure.repository;

import com.twinfang.sejongcampus.feed.application.dto.response.FeedMemberResponse;
import com.twinfang.sejongcampus.feed.application.dto.response.FeedMemberResponse.Official;
import com.twinfang.sejongcampus.feed.application.dto.response.UploaderResponse;
import com.twinfang.sejongcampus.event.core.EventHostType;
import com.twinfang.sejongcampus.file.infrastructure.properties.FileProperties;
import com.twinfang.sejongcampus.member.core.AdmissionYear;
import com.twinfang.sejongcampus.member.core.Avatar;
import com.twinfang.sejongcampus.official.infrastructure.repository.OfficialSql;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 올린 회원 m이나 단체 a를 읽는다. 단체로 올린 것에는 실제로 올린 학생을 author에 넣지 않는다 */
@Component
@RequiredArgsConstructor
class FeedAuthorSql {

  static final String MEMBER_COLUMNS =
      " m.id AS author_id, m.name AS author_name, m.student_id AS author_student_id, m.major AS author_major, m.avatar AS author_avatar, m.photo_url AS author_photo_url ";

  private final FileProperties fileProperties;

  /** 별칭이 alias인 글, 댓글, 스토리의 m과 a */
  static String join(String alias) {
    return " LEFT JOIN member m ON m.id = %1$s.member_id LEFT JOIN official_account a ON a.id = %1$s.account_id ".formatted(alias);
  }

  static String columns(String alias) {
    return MEMBER_COLUMNS + """
        , a.id AS account_id, a.name AS account_name, a.type AS account_type, %2$s AS logo_key,
          (coalesce(m.id = :viewerId, FALSE) OR %3$s) AS mine,
          (SELECT u.name FROM member u WHERE u.id = %1$s.posted_by AND %4$s) AS uploader_name, %1$s.posted_by = :viewerId AS uploaded_by_me
        """.formatted(alias, OfficialSql.LOGO_KEY, OfficialSql.OPERATED, OfficialSql.UPLOADER_SHOWN);
  }

  static FeedMemberResponse readMember(ResultSet rs) throws SQLException {
    return new FeedMemberResponse(rs.getObject("author_id", UUID.class), rs.getString("author_name"),
        AdmissionYear.of(rs.getString("author_student_id")), rs.getString("author_major"), Avatar.valueOf(rs.getString("author_avatar")), rs.getString("author_photo_url"));
  }

  FeedMemberResponse read(ResultSet rs) throws SQLException {
    UUID accountId = rs.getObject("account_id", UUID.class);
    if (accountId == null) {
      return readMember(rs);
    }
    String logoKey = rs.getString("logo_key");
    return FeedMemberResponse.of(accountId, rs.getString("account_name"),
        new Official(EventHostType.valueOf(rs.getString("account_type")), logoKey == null ? null : fileProperties.publicUrl(logoKey)));
  }

  /** 같은 단체를 맡은 학생이 볼 때만 있다 */
  static UploaderResponse readUploader(ResultSet rs) throws SQLException {
    String name = rs.getString("uploader_name");
    return name == null ? null : new UploaderResponse(name, rs.getBoolean("uploaded_by_me"));
  }
}
