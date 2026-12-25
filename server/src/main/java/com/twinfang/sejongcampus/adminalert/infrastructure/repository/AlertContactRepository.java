package com.twinfang.sejongcampus.adminalert.infrastructure.repository;

import com.twinfang.sejongcampus.adminalert.infrastructure.entity.AlertContact;
import java.util.List;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;

public interface AlertContactRepository extends JpaRepository<AlertContact, UUID> {

  List<AlertContact> findAllByOrderByCreatedAt();
}
