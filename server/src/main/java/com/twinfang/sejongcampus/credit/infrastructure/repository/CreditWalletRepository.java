package com.twinfang.sejongcampus.credit.infrastructure.repository;

import com.twinfang.sejongcampus.credit.infrastructure.entity.CreditWallet;
import jakarta.persistence.LockModeType;
import java.time.LocalDate;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface CreditWalletRepository extends JpaRepository<CreditWallet, UUID> {

  // 동시에 바꿔도 잔액이 틀어지지 않게 트랜잭션이 끝날 때까지 지갑 행을 잠근다
  @Lock(LockModeType.PESSIMISTIC_WRITE)
  @Query("select w from CreditWallet w where w.memberId = :memberId")
  Optional<CreditWallet> findForUpdate(UUID memberId);

  @Query("select coalesce(sum(w.paid + w.earned), 0) from CreditWallet w")
  long sumBalance();

  // 새로 만들었으면 1이다
  @Modifying
  @Query(value = "INSERT INTO credit_wallet (member_id) VALUES (:memberId) ON CONFLICT DO NOTHING", nativeQuery = true)
  int createIfAbsent(UUID memberId);

  // 가입 크레딧을 처음 받는 학번이면 1이다
  @Modifying
  @Query(value = "INSERT INTO signup_credit_grant (student_hash) VALUES (:studentHash) ON CONFLICT DO NOTHING", nativeQuery = true)
  int recordSignupGrant(String studentHash);

  // 가입 크레딧이 0이던 때에 가입했거나 크레딧이 생기기 전에 탈퇴한 학생은 가입 크레딧 기록이 없어 다른 기록도 본다
  @Query(value = """
      SELECT EXISTS (SELECT 1 FROM signup_credit_grant WHERE student_hash = :signupHash)
          OR EXISTS (SELECT 1 FROM daily_credit_grant WHERE student_hash = :dailyHash)
          OR EXISTS (SELECT 1 FROM withdrawn_question_usage WHERE student_id = :studentId)""", nativeQuery = true)
  boolean hasJoined(String signupHash, String dailyHash, String studentId);

  // 그날 처음 접속한 학번이면 1이다. 동시에 불러도 한 번만 1이다. 어제도 왔으면 이어진 날 수를 늘린다
  @Modifying
  @Query(value = """
      INSERT INTO daily_credit_grant (student_hash, granted_on) VALUES (:studentHash, :day)
      ON CONFLICT (student_hash) DO UPDATE SET granted_on = EXCLUDED.granted_on,
          streak_days = CASE WHEN daily_credit_grant.granted_on = EXCLUDED.granted_on - 1
              THEN daily_credit_grant.streak_days + 1 ELSE 1 END
      WHERE daily_credit_grant.granted_on < EXCLUDED.granted_on""", nativeQuery = true)
  int recordDailyGrant(String studentHash, LocalDate day);

  @Query(value = "SELECT streak_days FROM daily_credit_grant WHERE student_hash = :studentHash", nativeQuery = true)
  Optional<Integer> findStreakDays(String studentHash);
}
