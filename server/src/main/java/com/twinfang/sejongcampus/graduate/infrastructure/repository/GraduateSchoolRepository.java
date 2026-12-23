package com.twinfang.sejongcampus.graduate.infrastructure.repository;

import com.twinfang.sejongcampus.graduate.infrastructure.entity.GraduateSchool;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface GraduateSchoolRepository extends JpaRepository<GraduateSchool, UUID> {

  Optional<GraduateSchool> findByName(String name);
}
