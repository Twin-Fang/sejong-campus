package com.twinfang.sejongcampus.club.infrastructure.repository;

import com.twinfang.sejongcampus.club.infrastructure.entity.ClubEventForm;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface ClubEventFormRepository extends JpaRepository<ClubEventForm, UUID> {
}
