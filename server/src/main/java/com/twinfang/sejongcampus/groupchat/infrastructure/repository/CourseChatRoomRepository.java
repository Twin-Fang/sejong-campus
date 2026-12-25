package com.twinfang.sejongcampus.groupchat.infrastructure.repository;

import com.twinfang.sejongcampus.academic.core.Term;
import com.twinfang.sejongcampus.chat.core.ChatRoomKind;
import java.util.Collection;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 학기, 과목, 분반마다 하나인 채팅방. 참여자와 대화는 채팅이 갖는다 */
@Repository
@RequiredArgsConstructor
public class CourseChatRoomRepository {

  private final JdbcClient jdbcClient;

  public record CourseChatRoom(UUID id, String courseNumber, String section) {
  }

  /** 과목 채팅방에 지금 함께 있는 학생 */
  public record Classmate(UUID courseId, String courseName, String section, UUID memberId) {
  }

  /** 동시에 불러도 하나만 생긴다 */
  public UUID findOrCreate(Term term, String courseNumber, String section, String name) {
    jdbcClient.sql("""
            INSERT INTO course_chat_room (year, term_code, course_number, section, name)
            VALUES (:year, :termCode, :courseNumber, :section, :name) ON CONFLICT DO NOTHING""")
        .param("year", term.year()).param("termCode", term.code())
        .param("courseNumber", courseNumber).param("section", section).param("name", name)
        .update();
    return jdbcClient.sql("""
            SELECT id FROM course_chat_room
            WHERE year = :year AND term_code = :termCode AND course_number = :courseNumber AND section = :section""")
        .param("year", term.year()).param("termCode", term.code())
        .param("courseNumber", courseNumber).param("section", section)
        .query(UUID.class).single();
  }

  public List<CourseChatRoom> findAll(Term term, Collection<String> courseNumbers) {
    return jdbcClient.sql("""
            SELECT id, course_number, section FROM course_chat_room
            WHERE year = :year AND term_code = :termCode AND course_number IN (:courseNumbers)""")
        .param("year", term.year()).param("termCode", term.code()).param("courseNumbers", courseNumbers)
        .query(CourseChatRoom.class).list();
  }

  public Map<UUID, String> findSections(Collection<UUID> ids) {
    return jdbcClient.sql("SELECT id, course_number, section FROM course_chat_room WHERE id IN (:ids)")
        .param("ids", ids)
        .query(CourseChatRoom.class).list().stream()
        .collect(Collectors.toMap(CourseChatRoom::id, CourseChatRoom::section));
  }

  public List<Classmate> findClassmates(UUID memberId) {
    return jdbcClient.sql("""
            SELECT c.id AS course_id, c.name AS course_name, c.section, p.member_id
            FROM chat_participant me JOIN chat_room r ON r.id = me.room_id AND r.kind = :kind
            JOIN course_chat_room c ON c.id = r.target_id
            JOIN chat_participant p ON p.room_id = r.id AND p.id <> me.id AND p.left_at IS NULL
            WHERE me.member_id = :memberId AND me.left_at IS NULL
            ORDER BY c.year DESC, c.term_code DESC, c.name, c.id""")
        .param("kind", ChatRoomKind.COURSE_GROUP.name()).param("memberId", memberId)
        .query(Classmate.class).list();
  }
}
