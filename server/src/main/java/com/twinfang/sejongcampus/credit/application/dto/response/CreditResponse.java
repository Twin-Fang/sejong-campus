package com.twinfang.sejongcampus.credit.application.dto.response;

import com.twinfang.sejongcampus.credit.infrastructure.entity.CreditHistory;
import com.twinfang.sejongcampus.credit.infrastructure.entity.CreditWallet;
import java.time.Instant;
import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.web.PagedModel;

// examDebt는 환불했는데 이미 써서 회수하지 못한 판매 크레딧이다. 다음 판매 크레딧에서 뺀다
public record CreditResponse(int balance, int paid, int earned, int examDebt, PagedModel<History> histories) {

  public record History(UUID id, String label, int amount, int balance, String reason, String handledBy, Instant createdAt) {

    // 처리한 관리자의 이름은 관리자에게만 보낸다
    public static History of(CreditHistory history, boolean forAdmin) {
      return new History(history.getId(), history.getType().getLabel(),
          history.getPaidAmount() + history.getEarnedAmount(), history.getBalance(), history.getReason(),
          forAdmin ? history.getHandledBy() : null, history.getCreatedAt());
    }
  }

  public static CreditResponse of(CreditWallet wallet, int examDebt, Page<CreditHistory> histories, boolean forAdmin) {
    return new CreditResponse(wallet.balance(), wallet.getPaid(), wallet.getEarned(), examDebt,
        new PagedModel<>(histories.map(history -> History.of(history, forAdmin))));
  }
}
