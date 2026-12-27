package com.twinfang.sejongcampus.promotion.application.dto.response;

import java.time.Instant;
import java.util.List;

/**
 * 모두에게 보이는 결과. applicantCount는 추첨이면 뽑을 때 있던 응모자, 선착순이면 누른 학생 수다. decidedAt은 뽑은 때이거나 모두 나간 때다.
 * 학생은 가운데를 가린 이름으로만 보이고 회원 번호와 학번은 넣지 않는다
 */
public record PromotionResultResponse(Instant decidedAt, int applicantCount, List<PrizeWinners> prizes, List<Redraw> redraws) {

  /** winnerCount는 받은 학생 수다. 탈퇴한 학생은 people에 없어서 더 적을 수 있다 */
  public record PrizeWinners(String name, List<Winner> people) {
  }

  public record Winner(String label, boolean me) {
  }

  public record Redraw(String prizeName, int count, String reason, Instant drawnAt) {
  }
}
