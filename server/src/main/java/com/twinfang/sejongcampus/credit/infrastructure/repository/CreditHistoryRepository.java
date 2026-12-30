package com.twinfang.sejongcampus.credit.infrastructure.repository;

import com.twinfang.sejongcampus.credit.core.CreditHistoryType;
import com.twinfang.sejongcampus.credit.infrastructure.entity.CreditHistory;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import java.time.Instant;
import java.util.Collection;
import java.util.List;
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

  // 돌려받은 질문은 질문과 같은 줄에 합친다. 시간표 마법사는 종류가 AI 질문과 같아 사유로 나눈다
  @Query(value = """
      SELECT replace(type, 'QUESTION_REFUND', 'QUESTION') AS type,
        type LIKE 'QUESTION%' AND coalesce(reason, '') = :wizardReason AS wizard,
        coalesce(sum(paid_amount + earned_amount) FILTER (WHERE type <> 'QUESTION_REFUND' AND paid_amount + earned_amount > 0), 0) AS given,
        coalesce(-sum(paid_amount + earned_amount) FILTER (WHERE type = 'QUESTION_REFUND' OR paid_amount + earned_amount < 0), 0) AS used
      FROM credit_history WHERE created_at >= :from AND created_at < :until
      GROUP BY 1, 2 ORDER BY given DESC, used DESC""", nativeQuery = true)
  List<TypeTotal> sumByType(Instant from, Instant until, String wizardReason);

  interface TypeTotal {

    String getType();

    boolean getWizard();

    long getGiven();

    long getUsed();
  }

  interface Total {

    long getGiven();

    long getUsed();
  }

  interface MemberHistory {

    CreditHistory getHistory();

    Member getMember();
  }
}
