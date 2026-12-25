package com.twinfang.sejongcampus.market.application.dto.request;

import com.twinfang.sejongcampus.common.core.WebLink;
import com.twinfang.sejongcampus.community.core.AuthorDisplay;
import com.twinfang.sejongcampus.market.core.BookCondition;
import com.twinfang.sejongcampus.market.core.ItemCategory;
import com.twinfang.sejongcampus.market.core.MarketType;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * 먼저 설치한 앱은 type을 보내지 않고, 그때는 중고 책이다. authorDisplay는 올릴 때만 쓴다.
 * price는 가격, 1인 금액, 사례금이다. place는 만날 곳, 나눌 곳, 장소다. capacity는 글쓴이도 센다.
 * deadline은 공동구매의 마감, 같이 먹기의 만나는 시각, 심부름을 끝낼 시각이다.
 */
public record MarketItemRequest(
    MarketType type,
    ItemCategory category,
    @NotBlank(message = "제목을 적어 주세요.") @Size(max = 100, message = "제목은 100자까지 쓸 수 있어요.") String title,
    @Size(max = 50, message = "과목은 50자까지 쓸 수 있어요.") String course,
    @NotNull(message = "금액을 적어 주세요.") @Min(value = 0, message = "금액을 다시 확인해 주세요.")
    @Max(value = 100_000_000, message = "금액은 1억 원까지 적을 수 있어요.") Integer price,
    @NotNull(message = "물건 상태를 골라 주세요.") BookCondition condition,
    Boolean brandNew,
    @NotBlank(message = "장소를 적어 주세요.") @Size(max = 50, message = "장소는 50자까지 쓸 수 있어요.") String place,
    @NotBlank(message = "설명을 적어 주세요.") @Size(max = 2000, message = "설명은 2,000자까지 쓸 수 있어요.") String content,
    @Pattern(regexp = WebLink.HTTP_PATTERN, message = WebLink.HTTP_MESSAGE) @Size(max = 500, message = "주소는 500자까지 쓸 수 있어요.") String linkUrl,
    @Min(value = 2, message = "인원은 나를 포함해 2명부터 정할 수 있어요.") @Max(value = 100, message = "인원은 100명까지 정할 수 있어요.") Integer capacity,
    Instant deadline,
    @NotNull List<@NotNull UUID> imageIds,
    AuthorDisplay authorDisplay) {

  // 종류에 없는 값은 버린다. 이전 서버와 앱은 price와 condition이 비면 읽지 못해서 없는 종류에도 값을 채운다
  public MarketItemRequest {
    boolean usedGoods = type == null || type == MarketType.USED_GOODS;
    category = type == MarketType.USED_GOODS ? category : null;
    course = course == null || !usedGoods || category != null && category != ItemCategory.BOOK ? "" : course.strip();
    if (type == MarketType.MEAL) {
      price = 0;
    }
    brandNew = usedGoods ? brandNew : Boolean.FALSE;
    if (!usedGoods) {
      condition = BookCondition.GOOD;
    } else if (Boolean.TRUE.equals(brandNew)) {
      condition = BookCondition.LIKE_NEW;
    }
    linkUrl = type == MarketType.GROUP_BUY ? WebLink.blankToNull(linkUrl) : null;
    capacity = isGathering(type) ? capacity : null;
    deadline = usedGoods ? null : deadline;
  }

  @AssertTrue(message = "물건 분류를 골라 주세요.")
  public boolean isCategoryChosen() {
    return type != MarketType.USED_GOODS || category != null;
  }

  @AssertTrue(message = "상품 링크를 적어 주세요.")
  public boolean isLinkWritten() {
    return type != MarketType.GROUP_BUY || linkUrl != null;
  }

  @AssertTrue(message = "모을 인원을 정해 주세요.")
  public boolean isCapacityChosen() {
    return !isGathering(type) || capacity != null;
  }

  @AssertTrue(message = "날짜와 시간을 골라 주세요.")
  public boolean isDeadlineChosen() {
    return type == null || type == MarketType.USED_GOODS || deadline != null;
  }

  private static boolean isGathering(MarketType type) {
    return type == MarketType.GROUP_BUY || type == MarketType.MEAL;
  }
}
