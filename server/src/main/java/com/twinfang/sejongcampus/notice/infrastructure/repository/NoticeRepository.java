package com.twinfang.sejongcampus.notice.infrastructure.repository;

import com.twinfang.sejongcampus.notice.infrastructure.entity.Notice;
import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

public interface NoticeRepository extends JpaRepository<Notice, UUID> {

  Optional<Notice> findByCategoryAndArticleNo(String category, String articleNo);

  Page<Notice> findByCategory(String category, Pageable pageable);

  @Query("select n.articleNo from Notice n where n.category = :category")
  List<String> findArticleNosByCategory(String category);
}
