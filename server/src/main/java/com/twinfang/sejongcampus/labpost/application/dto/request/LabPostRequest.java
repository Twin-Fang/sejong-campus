package com.twinfang.sejongcampus.labpost.application.dto.request;

import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.labpost.core.LabPostType;
import com.twinfang.sejongcampus.labpost.core.LabTarget;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import java.time.LocalDate;
import java.util.List;
import java.util.Set;
import java.util.UUID;

// authorDisplay는 올릴 때만 쓴다. 고칠 때 professorKey가 null이면 연구실을, fileIds가 null이면 붙인 파일을 그대로 둔다
public record LabPostRequest(
    @NotNull(message = "모집 글인지 홍보 글인지 골라 주세요.") LabPostType type,
    @NotBlank(message = "제목을 적어 주세요.") @Size(max = 100, message = "제목은 100자까지 쓸 수 있어요.") String title,
    @NotBlank(message = "내용을 적어 주세요.") @Size(max = 10000, message = "내용은 10,000자까지 쓸 수 있어요.") String content,
    String professorKey,
    @NotNull(message = "연구분야를 확인해 주세요.") @Size(max = 200, message = "연구분야는 200자까지 쓸 수 있어요.") String researchField,
    @NotNull(message = "모집 대상을 골라 주세요.") Set<@NotNull(message = "모집 대상을 골라 주세요.") LabTarget> targets,
    LocalDate startsOn,
    LocalDate endsOn,
    @NotNull(message = "지원 방법을 적어 주세요.") @Size(max = 500, message = "지원 방법은 500자까지 쓸 수 있어요.") String applyMethod,
    AuthorDisplay authorDisplay,
    @Size(max = 5, message = "파일은 5개까지 붙일 수 있어요.") List<@NotNull(message = "파일을 다시 확인해 주세요.") UUID> fileIds) {

  @AssertTrue(message = "모집 대상을 하나 이상 골라 주세요.")
  public boolean isTargetsChosen() {
    return type != LabPostType.RECRUIT || targets == null || !targets.isEmpty();
  }

  @AssertTrue(message = "지원 방법을 적어 주세요.")
  public boolean isApplyMethodWritten() {
    return type != LabPostType.RECRUIT || applyMethod == null || !applyMethod.isBlank();
  }

  @AssertTrue(message = "마감일은 시작일과 같거나 그 뒤로 골라 주세요.")
  public boolean isPeriodOrdered() {
    return startsOn == null || endsOn == null || !endsOn.isBefore(startsOn);
  }

  @AssertTrue(message = "모집 대상, 기간, 지원 방법은 모집 글에만 적을 수 있어요.")
  public boolean isPromotionPlain() {
    return type != LabPostType.PROMOTION
        || (targets == null || targets.isEmpty()) && startsOn == null && endsOn == null && (applyMethod == null || applyMethod.isBlank());
  }
}
