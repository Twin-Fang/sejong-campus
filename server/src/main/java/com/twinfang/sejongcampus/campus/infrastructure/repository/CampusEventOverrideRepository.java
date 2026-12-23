package com.twinfang.sejongcampus.campus.infrastructure.repository;

import com.twinfang.sejongcampus.campus.infrastructure.entity.CampusEventOverride;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface CampusEventOverrideRepository extends JpaRepository<CampusEventOverride, UUID> {
}
