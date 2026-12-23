package com.twinfang.sejongcampus.search.application.service;

import com.twinfang.sejongcampus.admin.application.service.SettingService;
import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import com.twinfang.sejongcampus.search.infrastructure.repository.QuestionHistoryRepository;
import com.twinfang.sejongcampus.search.infrastructure.repository.WithdrawnQuestionUsageRepository;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

// 답변마다 Claude 비용이 들어 학생마다 하루 질문 수를 막는다
@Component
@RequiredArgsConstructor
public class QuestionLimiter {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");

  private final SettingService settingService;
  private final QuestionHistoryRepository questionHistoryRepository;
  private final WithdrawnQuestionUsageRepository withdrawnQuestionUsageRepository;
  private final MemberRepository memberRepository;

  public int remaining(UUID memberId) {
    LocalDate today = LocalDate.now(SEOUL);
    int used = questionHistoryRepository.countByMemberIdAndCreatedAtGreaterThanEqual(
        memberId, countedFrom(memberId, today))
        + withdrawnQuestionUsageRepository.count(memberId, today);
    return Math.max(0, settingService.getInt(SettingDefinition.DAILY_QUESTION_LIMIT) - used);
  }

  // 회원을 지우면 질문 기록도 지워지므로 탈퇴 트랜잭션에서 지우기 전에 부른다
  public void keepTodayUsage(UUID memberId) {
    LocalDate today = LocalDate.now(SEOUL);
    withdrawnQuestionUsageRepository.deleteBefore(today);
    withdrawnQuestionUsageRepository.add(memberId, today, countedFrom(memberId, today).atZone(SEOUL).toOffsetDateTime());
  }

  // 관리자가 오늘 초기화했으면 그 뒤의 질문만 센다
  private Instant countedFrom(UUID memberId, LocalDate today) {
    Instant startOfDay = today.atStartOfDay(SEOUL).toInstant();
    return memberRepository.findQuestionResetAt(memberId).filter(startOfDay::isBefore).orElse(startOfDay);
  }
}
