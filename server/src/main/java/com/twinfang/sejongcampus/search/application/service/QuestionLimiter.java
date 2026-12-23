package com.twinfang.sejongcampus.search.application.service;

import com.twinfang.sejongcampus.admin.application.service.SettingService;
import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import com.twinfang.sejongcampus.search.infrastructure.repository.QuestionHistoryRepository;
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

  public int remaining(UUID memberId) {
    int used = questionHistoryRepository.countByMemberIdAndCreatedAtGreaterThanEqual(
        memberId, LocalDate.now(SEOUL).atStartOfDay(SEOUL).toInstant());
    return Math.max(0, settingService.getInt(SettingDefinition.DAILY_QUESTION_LIMIT) - used);
  }
}
