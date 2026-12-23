package com.twinfang.sejongcampus.admin.infrastructure.repository;

import com.twinfang.sejongcampus.admin.infrastructure.entity.SettingHistory;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface SettingHistoryRepository extends JpaRepository<SettingHistory, Long> {

  List<SettingHistory> findBySettingKeyOrderByIdDesc(String settingKey);

  boolean existsBySettingKey(String settingKey);
}
