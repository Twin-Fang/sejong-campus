package com.twinfang.sejongcampus.studentnews.application.dto.request;

import com.twinfang.sejongcampus.common.core.WebLink;
import com.twinfang.sejongcampus.studentnews.core.StudentNewsContent;
import com.twinfang.sejongcampus.studentnews.core.StudentNewsKind;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.util.List;
import java.util.UUID;
import org.hibernate.validator.constraints.UniqueElements;

/**
 * clubId와 groupId가 모두 비어 있으면 본인 이름으로 올린다. groupId는 동아리가 아닌 단체의 공식 계정이다.
 * 고칠 때는 올린 이름을 바꿀 수 없어 둘을 보지 않는다. 관리자는 바꿀 수 있다
 */
public record StudentNewsRequest(
    UUID clubId,
    UUID groupId,
    @NotNull(message = "어떤 소식인지 골라 주세요.") StudentNewsKind kind,
    @NotBlank(message = "제목을 적어 주세요.") @Size(max = 60, message = "제목은 60자까지 쓸 수 있어요.") String title,
    @NotNull(message = "시작하는 때를 골라 주세요.") Instant startsAt,
    @NotNull(message = "끝나는 때를 골라 주세요.") Instant endsAt,
    @Size(max = 100, message = "장소는 100자까지 쓸 수 있어요.") String place,
    @NotBlank(message = "내용을 적어 주세요.") @Size(max = 1000, message = "내용은 1,000자까지 쓸 수 있어요.") String description,
    @Pattern(regexp = WebLink.HTTP_PATTERN, message = WebLink.HTTP_MESSAGE) @Size(max = 500, message = "링크는 500자까지 쓸 수 있어요.") String linkUrl,
    @NotNull(message = "포스터를 올려 주세요.") @Size(min = 1, max = 5, message = "포스터는 1장부터 5장까지 올릴 수 있어요.")
    @UniqueElements(message = "같은 포스터를 두 번 넣었어요. 하나를 빼 주세요.") List<@NotNull(message = "포스터를 다시 올려 주세요.") UUID> posterIds) {

  public StudentNewsRequest {
    title = title == null ? null : title.strip();
    description = description == null ? null : description.strip();
    place = place == null || place.isBlank() ? null : place.strip();
    linkUrl = WebLink.blankToNull(linkUrl);
  }

  @AssertTrue(message = "끝나는 때를 시작하는 때보다 뒤로 골라 주세요.")
  public boolean isOrdered() {
    return startsAt == null || endsAt == null || endsAt.isAfter(startsAt);
  }

  @AssertTrue(message = "올릴 이름을 하나만 골라 주세요.")
  public boolean isSingleHost() {
    return clubId == null || groupId == null;
  }

  /** 올릴 동아리나 단체의 계정. 본인 이름이면 null이다 */
  public UUID hostId() {
    return groupId == null ? clubId : groupId;
  }

  public StudentNewsContent toContent() {
    return new StudentNewsContent(kind, title, startsAt, endsAt, place, description, linkUrl, posterIds);
  }
}
