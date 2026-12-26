package com.twinfang.sejongcampus.official.application.service;

import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.official.core.OfficialAccount;
import com.twinfang.sejongcampus.official.core.OfficialRole;
import com.twinfang.sejongcampus.official.infrastructure.repository.OfficialAccountRepository;
import java.util.UUID;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Component;

/** 단체의 이름으로 무엇을 할 수 있는지는 모두 여기서 정한다. 요청마다 다시 확인해서 빠진 학생은 바로 할 수 없다 */
@Component
@RequiredArgsConstructor
public class OfficialAccess {

  private final OfficialAccountRepository accountRepository;

  /** 단체의 이름으로 올릴 수 있으면 그 단체를 준다 */
  public OfficialAccount requireWritable(UUID accountId, UUID memberId) {
    OfficialAccount account = accountRepository.find(accountId).orElseThrow(() -> new CustomException(ErrorCode.OFFICIAL_OPERATOR_ONLY));
    requireOperator(accountId, memberId);
    requireOpen(account);
    return account;
  }

  public boolean isOpen(UUID accountId) {
    return accountRepository.find(accountId).filter(OfficialAccount::open).isPresent();
  }

  public void requireOpen(UUID accountId) {
    if (!isOpen(accountId)) {
      throw new CustomException(ErrorCode.OFFICIAL_ACCOUNT_CLOSED);
    }
  }

  OfficialRole requireOperator(UUID accountId, UUID memberId) {
    return accountRepository.findRole(accountId, memberId).orElseThrow(() -> new CustomException(ErrorCode.OFFICIAL_OPERATOR_ONLY));
  }

  void requireLeader(UUID accountId, UUID memberId) {
    if (requireOperator(accountId, memberId) != OfficialRole.LEADER) {
      throw new CustomException(ErrorCode.OFFICIAL_LEADER_ONLY);
    }
  }

  private void requireOpen(OfficialAccount account) {
    if (!account.open()) {
      throw new CustomException(ErrorCode.OFFICIAL_ACCOUNT_CLOSED);
    }
  }
}
