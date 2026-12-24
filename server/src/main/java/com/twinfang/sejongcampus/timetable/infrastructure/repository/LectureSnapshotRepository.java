package com.twinfang.sejongcampus.timetable.infrastructure.repository;

import com.twinfang.sejongcampus.timetable.infrastructure.entity.LectureSnapshot;
import org.springframework.data.jpa.repository.JpaRepository;

public interface LectureSnapshotRepository extends JpaRepository<LectureSnapshot, String> {
}
