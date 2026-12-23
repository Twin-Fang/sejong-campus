package com.twinfang.sejongcampus.credit.infrastructure.repository;

import com.twinfang.sejongcampus.credit.core.CreditHistoryType;
import com.twinfang.sejongcampus.credit.infrastructure.entity.CreditHistory;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import java.util.Collection;
import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

public interface CreditHistoryRepository extends JpaRepository<CreditHistory, UUID> {

  // id는 만든 순서를 따르므로 같은 시각의 내역도 순서가 바뀌지 않는다
  Page<CreditHistory> findByMemberIdOrderByCreatedAtDescIdDesc(UUID memberId, Pageable pageable);

  // query는 학번이나 이름의 앞부분이다. 비어 있으면 모든 회원이다
  @Query("""
      select h as history, m as member from CreditHistory h join Member m on m.id = h.memberId
      where h.type in :types and (m.studentId like concat(:query, '%') or m.name like concat(:query, '%'))
      order by h.createdAt desc, h.id desc""")
  Page<MemberHistory> search(String query, Collection<CreditHistoryType> types, Pageable pageable);

  interface MemberHistory {

    CreditHistory getHistory();

    Member getMember();
  }
}
