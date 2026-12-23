package com.twinfang.sejongcampus.credit.application.dto.response;

import com.twinfang.sejongcampus.credit.application.dto.response.CreditResponse.History;
import com.twinfang.sejongcampus.credit.infrastructure.repository.CreditHistoryRepository.MemberHistory;

public record MemberCreditHistoryResponse(CreditMemberResponse member, History history) {

  public static MemberCreditHistoryResponse from(MemberHistory found) {
    return new MemberCreditHistoryResponse(CreditMemberResponse.from(found.getMember()), History.of(found.getHistory(), true));
  }
}
