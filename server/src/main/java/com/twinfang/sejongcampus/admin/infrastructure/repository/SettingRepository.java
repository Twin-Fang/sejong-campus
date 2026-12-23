package com.twinfang.sejongcampus.admin.infrastructure.repository;

import com.twinfang.sejongcampus.admin.infrastructure.entity.Setting;
import org.springframework.data.jpa.repository.JpaRepository;

public interface SettingRepository extends JpaRepository<Setting, String> {
}
