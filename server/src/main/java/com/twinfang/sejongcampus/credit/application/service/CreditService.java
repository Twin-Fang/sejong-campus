package com.twinfang.sejongcampus.credit.application.service;

import com.twinfang.sejongcampus.admin.application.service.SettingService;
import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.credit.application.dto.request.CreditAdjustRequest;
import com.twinfang.sejongcampus.credit.application.dto.response.CreditMemberResponse;
import com.twinfang.sejongcampus.credit.application.dto.response.CreditResponse;
import com.twinfang.sejongcampus.credit.core.CreditHistoryType;
import com.twinfang.sejongcampus.credit.infrastructure.entity.CreditHistory;
import com.twinfang.sejongcampus.credit.infrastructure.entity.CreditWallet;
import com.twinfang.sejongcampus.credit.infrastructure.repository.CreditHistoryRepository;
import com.twinfang.sejongcampus.credit.infrastructure.repository.CreditWalletRepository;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.util.HexFormat;
import java.util.List;
import java.util.UUID;
import javax.crypto.Mac;
import javax.crypto.SecretKey;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class CreditService {

  private static final int PAGE_SIZE = 20;

  private final CreditWalletRepository creditWalletRepository;
  private final CreditHistoryRepository creditHistoryRepository;
  private final MemberRepository memberRepository;
  private final SettingService settingService;
  private final SecretKey jwtSecretKey;

  public boolean isEnabled() {
    return settingService.isOn(SettingDefinition.CREDIT_ENABLED);
  }

  // 지갑은 처음 볼 때 만든다. 그래서 이미 가입한 회원도 가입 크레딧을 한 번 받는다
  @Transactional
  public CreditResponse getCredit(UUID memberId, int page) {
    requireEnabled();
    Member member = memberRepository.findById(memberId)
        .orElseThrow(() -> new CustomException(ErrorCode.UNAUTHORIZED));
    return toResponse(open(member), page, false);
  }

  @Transactional
  public void openWallet(UUID memberId) {
    if (isEnabled()) {
      open(memberRepository.getReferenceById(memberId));
    }
  }

  @Transactional(readOnly = true)
  public List<CreditMemberResponse> searchMembers(String query) {
    return memberRepository.findTop20ByStudentIdStartingWithOrNameStartingWithOrderByStudentId(query, query).stream()
        .map(CreditMemberResponse::from)
        .toList();
  }

  @Transactional
  public CreditResponse getMemberCredit(UUID memberId, int page) {
    requireEnabled();
    return toResponse(open(findMember(memberId)), page, true);
  }

  @Transactional
  public CreditResponse adjust(UUID memberId, CreditAdjustRequest request, String handledBy) {
    requireEnabled();
    if (request.amount() == 0) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
    CreditWallet wallet = open(findMember(memberId));
    if (request.amount() > 0) {
      earn(wallet, CreditHistoryType.ADMIN, request.amount(), request.reason().strip(), handledBy);
    } else {
      spend(wallet, CreditHistoryType.ADMIN, -request.amount(), request.reason().strip(), handledBy);
    }
    return toResponse(wallet, 0, true);
  }

  private void earn(CreditWallet wallet, CreditHistoryType type, int amount, String reason, String handledBy) {
    change(wallet, type, 0, amount, reason, handledBy);
  }

  // 받은 크레딧부터 쓰고, 모자라면 산 크레딧을 쓴다
  private void spend(CreditWallet wallet, CreditHistoryType type, int amount, String reason, String handledBy) {
    if (wallet.balance() < amount) {
      throw new CustomException(ErrorCode.INSUFFICIENT_CREDIT);
    }
    int fromEarned = Math.min(wallet.getEarned(), amount);
    change(wallet, type, fromEarned - amount, -fromEarned, reason, handledBy);
  }

  private void change(CreditWallet wallet, CreditHistoryType type, int paid, int earned, String reason, String handledBy) {
    wallet.change(paid, earned);
    creditHistoryRepository.save(
        new CreditHistory(wallet.getMemberId(), type, paid, earned, wallet.balance(), reason, handledBy));
  }

  // 잠그지 않고 먼저 읽으면 JPA가 그 값을 다시 쓰므로, 지갑은 여기서 잠근 채로만 읽는다
  private CreditWallet open(Member member) {
    boolean created = creditWalletRepository.createIfAbsent(member.getId()) == 1;
    CreditWallet wallet = creditWalletRepository.findForUpdate(member.getId()).orElseThrow();
    int amount = settingService.getInt(SettingDefinition.CREDIT_SIGNUP_AMOUNT);
    if (created && amount > 0 && creditWalletRepository.recordSignupGrant(hash(member.getStudentId())) == 1) {
      earn(wallet, CreditHistoryType.SIGNUP, amount, null, null);
    }
    return wallet;
  }

  private Member findMember(UUID memberId) {
    return memberRepository.findById(memberId)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  private void requireEnabled() {
    if (!isEnabled()) {
      throw new CustomException(ErrorCode.CREDIT_DISABLED);
    }
  }

  private CreditResponse toResponse(CreditWallet wallet, int page, boolean forAdmin) {
    return CreditResponse.of(wallet, creditHistoryRepository.findByMemberIdOrderByCreatedAtDescIdDesc(
        wallet.getMemberId(), PageRequest.of(page, PAGE_SIZE)), forAdmin);
  }

  // 학번은 가짓수가 적어 그냥 해시하면 되찾을 수 있으므로 서버 키를 섞는다
  private String hash(String studentId) {
    try {
      Mac mac = Mac.getInstance("HmacSHA256");
      mac.init(jwtSecretKey);
      return HexFormat.of().formatHex(mac.doFinal(("signup-credit:" + studentId).getBytes(StandardCharsets.UTF_8)));
    } catch (GeneralSecurityException e) {
      throw new IllegalStateException(e);
    }
  }
}
