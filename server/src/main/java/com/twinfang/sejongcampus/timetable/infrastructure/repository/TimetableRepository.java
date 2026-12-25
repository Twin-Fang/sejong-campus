package com.twinfang.sejongcampus.timetable.infrastructure.repository;

import com.twinfang.sejongcampus.timetable.infrastructure.entity.Timetable;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.NativeQuery;
import org.springframework.transaction.annotation.Transactional;

public interface TimetableRepository extends JpaRepository<Timetable, UUID> {

  List<Timetable> findByMemberIdOrderByCreatedAt(UUID memberId);

  Optional<Timetable> findByIdAndMemberId(UUID id, UUID memberId);

  int countByMemberIdAndImportedFalse(UUID memberId);

  List<Timetable> findByYearAndTermCodeOrderByCreatedAt(int year, String termCode);

  @Transactional
  @Modifying
  @NativeQuery("UPDATE timetable SET is_main = (id = :id) WHERE member_id = :memberId AND year = :year AND term_code = :termCode")
  void changeMain(UUID memberId, int year, String termCode, UUID id);
}
