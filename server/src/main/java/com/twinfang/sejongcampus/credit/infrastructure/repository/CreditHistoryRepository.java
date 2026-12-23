package com.twinfang.sejongcampus.credit.infrastructure.repository;

import com.twinfang.sejongcampus.credit.infrastructure.entity.CreditHistory;
import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

public interface CreditHistoryRepository extends JpaRepository<CreditHistory, UUID> {

  // id는 만든 순서를 따르므로 같은 시각의 내역도 순서가 바뀌지 않는다
  Page<CreditHistory> findByMemberIdOrderByCreatedAtDescIdDesc(UUID memberId, Pageable pageable);
}
