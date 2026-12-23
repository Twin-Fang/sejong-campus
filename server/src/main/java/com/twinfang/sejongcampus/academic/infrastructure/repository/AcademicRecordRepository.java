package com.twinfang.sejongcampus.academic.infrastructure.repository;

import com.twinfang.sejongcampus.academic.infrastructure.entity.AcademicRecord;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface AcademicRecordRepository extends JpaRepository<AcademicRecord, UUID> {
}
