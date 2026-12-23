package com.twinfang.sejongcampus.timetable.infrastructure.repository;

import com.twinfang.sejongcampus.timetable.infrastructure.entity.Timetable;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface TimetableRepository extends JpaRepository<Timetable, UUID> {

  List<Timetable> findByMemberIdOrderByCreatedAt(UUID memberId);

  Optional<Timetable> findByIdAndMemberId(UUID id, UUID memberId);

  int countByMemberId(UUID memberId);
}
