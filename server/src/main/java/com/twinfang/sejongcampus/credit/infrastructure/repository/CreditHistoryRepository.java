package com.twinfang.sejongcampus.credit.infrastructure.repository;

import com.twinfang.sejongcampus.credit.core.CreditHistoryType;
import com.twinfang.sejongcampus.credit.infrastructure.entity.CreditHistory;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import java.time.Instant;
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

  // 답을 만들거나 찾지 못해 돌려준 크레딧은 지급이 아니라 덜 쓴 것으로 센다
  @Query("""
      select coalesce(sum(case when h.type <> QUESTION_REFUND and h.paidAmount + h.earnedAmount > 0
          then h.paidAmount + h.earnedAmount else 0 end), 0) as given,
        coalesce(sum(case when h.type = QUESTION_REFUND or h.paidAmount + h.earnedAmount < 0
          then -h.paidAmount - h.earnedAmount else 0 end), 0) as used
      from CreditHistory h where h.createdAt >= :from""")
  Total sumSince(Instant from);

  interface Total {

    long getGiven();

    long getUsed();
  }

  interface MemberHistory {

    CreditHistory getHistory();

    Member getMember();
  }
}
