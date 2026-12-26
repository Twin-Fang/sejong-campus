package com.twinfang.sejongcampus.classroom.infrastructure.repository;

import com.twinfang.sejongcampus.classroom.core.Reservation;
import java.sql.Timestamp;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.Collection;
import java.util.List;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Repository;

/** 우리 서비스에서 한 강의실 예약 가운데 사용하는 날 아침에 알릴 것만 둔다. 화면에 보이는 예약은 학교에서 읽는다 */
@Repository
@RequiredArgsConstructor
public class ClassroomReservationRepository {

  private final JdbcClient jdbcClient;

  public record Upcoming(UUID memberId, String number, String building, String room, LocalTime startTime, LocalTime endTime) {
  }

  public void save(UUID memberId, Reservation reservation) {
    jdbcClient.sql("""
            INSERT INTO classroom_reservation (member_id, number, building, room, use_date, start_time, end_time)
            VALUES (:memberId, :number, :building, :room, :date, :start, :end) ON CONFLICT DO NOTHING""")
        .param("memberId", memberId)
        .param("number", reservation.number())
        .param("building", reservation.building())
        .param("room", reservation.room())
        .param("date", reservation.date())
        .param("start", reservation.start())
        .param("end", reservation.end())
        .update();
  }

  public List<Upcoming> findByDate(LocalDate date) {
    return jdbcClient.sql("""
            SELECT member_id, number, building, room, start_time, end_time FROM classroom_reservation
            WHERE use_date = :date ORDER BY start_time, number""")
        .param("date", date)
        .query(Upcoming.class)
        .list();
  }

  /** 학교에 남아 있지 않은 예약을 지운다. 학교에 묻는 사이에 새로 한 예약은 since로 남긴다 */
  public void deleteCanceled(UUID memberId, Collection<String> remaining, Instant since) {
    jdbcClient.sql("""
            DELETE FROM classroom_reservation
            WHERE member_id = :memberId AND created_at < :since AND NOT (number = ANY (:remaining))""")
        .param("memberId", memberId)
        .param("since", Timestamp.from(since))
        .param("remaining", remaining.toArray(String[]::new))
        .update();
  }

  public void delete(UUID memberId, LocalDate date) {
    jdbcClient.sql("DELETE FROM classroom_reservation WHERE member_id = :memberId AND use_date = :date")
        .param("memberId", memberId)
        .param("date", date)
        .update();
  }

  public void deleteBefore(LocalDate date) {
    jdbcClient.sql("DELETE FROM classroom_reservation WHERE use_date < :date").param("date", date).update();
  }
}
