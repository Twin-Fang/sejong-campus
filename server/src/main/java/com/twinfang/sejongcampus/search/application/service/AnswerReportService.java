package com.twinfang.sejongcampus.search.application.service;

import com.twinfang.sejongcampus.admin.application.dto.response.AdminQuestionResponse;
import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import com.twinfang.sejongcampus.search.application.dto.response.AnswerReportResponse;
import com.twinfang.sejongcampus.search.core.AnswerReportReason;
import com.twinfang.sejongcampus.search.core.AnswerReportStatus;
import com.twinfang.sejongcampus.search.infrastructure.entity.QuestionHistory;
import com.twinfang.sejongcampus.search.infrastructure.repository.AnswerReportRepository;
import com.twinfang.sejongcampus.search.infrastructure.repository.AnswerReportRepository.AnswerReport;
import com.twinfang.sejongcampus.search.infrastructure.repository.QuestionHistoryRepository;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional
public class AnswerReportService {

  private final AnswerReportRepository answerReportRepository;
  private final QuestionHistoryRepository questionHistoryRepository;
  private final MemberRepository memberRepository;
  private final AdminActionRepository adminActionRepository;

  // 다른 학생의 답변이면 있는지도 알 수 없게 없는 답변과 똑같이 답한다
  public void report(UUID memberId, UUID questionHistoryId, AnswerReportReason reason) {
    questionHistoryRepository.findById(questionHistoryId)
        .filter(history -> history.getMemberId().equals(memberId))
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
    answerReportRepository.create(questionHistoryId, reason);
  }

  @Transactional(readOnly = true)
  public Page<AnswerReportResponse> getReports(boolean open, int page, int size) {
    Page<AnswerReport> reports = answerReportRepository.find(open, PageRequest.of(page, size));
    Map<UUID, QuestionHistory> histories = questionHistoryRepository.findAllById(
            reports.stream().map(AnswerReport::questionHistoryId).toList()).stream()
        .collect(Collectors.toMap(QuestionHistory::getId, Function.identity()));
    Map<UUID, Member> members = memberRepository.findAllById(
            histories.values().stream().map(QuestionHistory::getMemberId).distinct().toList()).stream()
        .collect(Collectors.toMap(Member::getId, Function.identity()));
    return reports.map(report -> {
      QuestionHistory history = histories.get(report.questionHistoryId());
      return new AnswerReportResponse(AdminQuestionResponse.of(history, members.get(history.getMemberId())),
          report.reason(), report.status(), report.createdAt(), report.handledAt(), report.handledBy());
    });
  }

  public void changeStatus(UUID questionHistoryId, AnswerReportStatus status, String admin) {
    if (!answerReportRepository.changeStatus(questionHistoryId, status, admin)) {
      throw new CustomException(ErrorCode.RESOURCE_NOT_FOUND);
    }
    UUID memberId = questionHistoryRepository.findById(questionHistoryId).orElseThrow().getMemberId();
    adminActionRepository.insert(admin, AdminActionType.valueOf("ANSWER_REPORT_" + status),
        memberRepository.findById(memberId).orElseThrow().getStudentId(), "");
  }
}
