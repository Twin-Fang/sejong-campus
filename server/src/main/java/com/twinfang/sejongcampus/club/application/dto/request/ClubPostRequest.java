package com.twinfang.sejongcampus.club.application.dto.request;

import com.fasterxml.jackson.annotation.JsonFormat;
import com.twinfang.sejongcampus.club.core.ClubApplyType;
import com.twinfang.sejongcampus.club.core.ClubPostType;
import com.twinfang.sejongcampus.club.core.RecruitProcess;
import com.twinfang.sejongcampus.club.core.RecruitQuestion;
import com.twinfang.sejongcampus.club.core.RecruitQuestionKind;
import com.twinfang.sejongcampus.club.core.RecruitStatus;
import com.twinfang.sejongcampus.common.core.WebLink;
import jakarta.validation.Valid;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;
import java.util.UUID;

/** 시각은 모집 글에만 쓰고, 비우면 하루 전체다. applyType과 questions는 모집 글에만 쓴다. recruitProcess가 null이면 지금 방식을 그대로 둔다. 옛 앱은 셋 다 보내지 않고, 그때는 링크가 있으면 LINK, 없으면 TEXT다 */
public record ClubPostRequest(
    @NotNull(message = "모집 글인지 소식인지 골라 주세요.") ClubPostType type,
    @NotBlank(message = "제목을 적어 주세요.") @Size(max = 60, message = "제목은 60자까지 쓸 수 있어요.") String title,
    @NotNull(message = "내용을 적어 주세요.") @Size(max = 3000, message = "내용은 3,000자까지 쓸 수 있어요.") String content,
    LocalDate startsOn,
    LocalDate endsOn,
    @JsonFormat(pattern = "HH:mm") LocalTime startsTime,
    @JsonFormat(pattern = "HH:mm") LocalTime endsTime,
    @Size(max = 100, message = "대상은 100자까지 쓸 수 있어요.") String target,
    @Size(max = 300, message = "지원 방법은 300자까지 쓸 수 있어요.") String applyMethod,
    @Pattern(regexp = WebLink.PATTERN, message = WebLink.MESSAGE) @Size(max = 500, message = "주소는 500자까지 쓸 수 있어요.") String linkUrl,
    UUID imageFileId,
    ClubApplyType applyType,
    @Size(max = 10, message = "질문은 10개까지 만들 수 있어요.") List<@NotNull(message = "질문을 적어 주세요.") @Valid RecruitQuestionRequest> questions,
    RecruitProcess recruitProcess) {

  public ClubPostRequest {
    startsTime = type == ClubPostType.RECRUIT && startsOn != null ? startsTime : null;
    endsTime = type == ClubPostType.RECRUIT && endsOn != null ? endsTime : null;
    linkUrl = applyType == ClubApplyType.TEXT && type == ClubPostType.RECRUIT ? null : WebLink.blankToNull(linkUrl);
    questions = questions == null ? List.of() : questions;
  }

  @AssertTrue(message = "모집을 시작하는 날을 골라 주세요.")
  public boolean isScheduled() {
    return type != ClubPostType.RECRUIT || startsOn != null;
  }

  @AssertTrue(message = "지원 방법이나 지원 링크를 적어 주세요.")
  public boolean isApplicable() {
    if (type != ClubPostType.RECRUIT || applyType == ClubApplyType.IN_APP) {
      return true;
    }
    return linkUrl != null || (applyType != ClubApplyType.LINK && applyMethod != null && !applyMethod.isBlank());
  }

  @AssertTrue(message = "끝나는 때는 시작하는 때보다 뒤여야 해요.")
  public boolean isOrdered() {
    return startsOn == null || endsOn == null || RecruitStatus.endsAt(endsOn, endsTime).isAfter(RecruitStatus.startsAt(startsOn, startsTime));
  }

  @AssertTrue(message = "모집 글에서는 사진으로 답을 받을 수 없어요. 다른 방법을 골라 주세요.")
  public boolean isPhotoless() {
    return questions.stream().noneMatch(question -> question != null && question.kind() == RecruitQuestionKind.PHOTO);
  }

  /** 세종캠퍼스로 받지 않으면 null이다 */
  public List<RecruitQuestion> toQuestions() {
    return type == ClubPostType.RECRUIT && applyType == ClubApplyType.IN_APP ? questions.stream().map(RecruitQuestionRequest::toQuestion).toList() : null;
  }
}
