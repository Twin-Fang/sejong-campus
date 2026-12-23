package com.twinfang.sejongcampus.credit.application.dto.response;

import com.twinfang.sejongcampus.credit.infrastructure.entity.CreditHistory;
import com.twinfang.sejongcampus.credit.infrastructure.entity.CreditWallet;
import java.time.Instant;
import java.util.UUID;
import org.springframework.data.domain.Page;
import org.springframework.data.web.PagedModel;

public record CreditResponse(int balance, int paid, int earned, PagedModel<History> histories) {

  public record History(UUID id, String label, int amount, int balance, String reason, String handledBy, Instant createdAt) {

    // 처리한 관리자의 이름은 관리자에게만 보낸다
    public static History of(CreditHistory history, boolean forAdmin) {
      return new History(history.getId(), history.getType().getLabel(),
          history.getPaidAmount() + history.getEarnedAmount(), history.getBalance(), history.getReason(),
          forAdmin ? history.getHandledBy() : null, history.getCreatedAt());
    }
  }

  public static CreditResponse of(CreditWallet wallet, Page<CreditHistory> histories, boolean forAdmin) {
    return new CreditResponse(wallet.balance(), wallet.getPaid(), wallet.getEarned(),
        new PagedModel<>(histories.map(history -> History.of(history, forAdmin))));
  }
}
