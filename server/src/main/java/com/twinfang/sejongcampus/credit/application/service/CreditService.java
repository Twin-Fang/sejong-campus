package com.twinfang.sejongcampus.credit.application.service;

import com.twinfang.sejongcampus.admin.application.service.SettingService;
import com.twinfang.sejongcampus.admin.core.AdminActionType;
import com.twinfang.sejongcampus.admin.core.SettingDefinition;
import com.twinfang.sejongcampus.admin.infrastructure.repository.AdminActionRepository;
import com.twinfang.sejongcampus.common.application.exception.CustomException;
import com.twinfang.sejongcampus.common.application.exception.ErrorCode;
import com.twinfang.sejongcampus.credit.application.dto.request.CreditAdjustRequest;
import com.twinfang.sejongcampus.credit.application.dto.request.CreditGrantRequest;
import com.twinfang.sejongcampus.credit.application.dto.response.CreditMemberResponse;
import com.twinfang.sejongcampus.credit.application.dto.response.CreditResponse;
import com.twinfang.sejongcampus.credit.application.dto.response.CreditRewardResponse;
import com.twinfang.sejongcampus.credit.application.dto.response.CreditSummaryResponse;
import com.twinfang.sejongcampus.credit.application.dto.response.MemberCreditHistoryResponse;
import com.twinfang.sejongcampus.credit.core.CreditHistoryType;
import com.twinfang.sejongcampus.credit.core.ExamPayment;
import com.twinfang.sejongcampus.credit.core.CreditStatus;
import com.twinfang.sejongcampus.credit.infrastructure.entity.CreditHistory;
import com.twinfang.sejongcampus.credit.infrastructure.entity.CreditWallet;
import com.twinfang.sejongcampus.credit.infrastructure.repository.CreditHistoryRepository.Total;
import com.twinfang.sejongcampus.credit.infrastructure.repository.CreditHistoryRepository;
import com.twinfang.sejongcampus.credit.infrastructure.repository.CreditRewardRepository;
import com.twinfang.sejongcampus.credit.infrastructure.repository.CreditWalletRepository;
import com.twinfang.sejongcampus.member.infrastructure.entity.Member;
import com.twinfang.sejongcampus.member.infrastructure.repository.MemberRepository;
import com.twinfang.sejongcampus.search.infrastructure.repository.QuestionHistoryRepository;
import java.nio.charset.StandardCharsets;
import java.security.GeneralSecurityException;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.EnumSet;
import java.util.HexFormat;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.function.BooleanSupplier;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import javax.crypto.Mac;
import javax.crypto.SecretKey;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.web.PagedModel;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
public class CreditService {

  private static final ZoneId SEOUL = ZoneId.of("Asia/Seoul");
  private static final int PAGE_SIZE = 20;

  private final CreditWalletRepository creditWalletRepository;
  private final CreditHistoryRepository creditHistoryRepository;
  private final CreditRewardRepository creditRewardRepository;
  private final MemberRepository memberRepository;
  private final SettingService settingService;
  private final SecretKey jwtSecretKey;
  private final QuestionHistoryRepository questionHistoryRepository;
  private final AdminActionRepository adminActionRepository;

  // 지갑은 처음 볼 때 만든다. 그래서 이미 가입한 회원도 가입 크레딧을 한 번 받는다
  @Transactional
  public CreditResponse getCredit(UUID memberId, int page) {
    Member member = memberRepository.findById(memberId)
        .orElseThrow(() -> new CustomException(ErrorCode.UNAUTHORIZED));
    return toResponse(open(member), page, false);
  }

  public CreditRewardResponse getRewards() {
    return new CreditRewardResponse(settingService.getInt(SettingDefinition.CREDIT_DAILY_AMOUNT),
        settingService.getInt(SettingDefinition.CREDIT_REVIEW_AMOUNT),
        settingService.getInt(SettingDefinition.CREDIT_LIKE_AMOUNT),
        settingService.getInt(SettingDefinition.CREDIT_LIKE_DAILY_LIMIT),
        settingService.getInt(SettingDefinition.CREDIT_EXAM_UPLOAD_AMOUNT),
        settingService.getInt(SettingDefinition.CREDIT_EXAM_LIKE_AMOUNT),
        Math.min(settingService.getInt(SettingDefinition.CREDIT_EXAM_SELLER_AMOUNT),
            settingService.getInt(SettingDefinition.CREDIT_EXAM_PRICE)));
  }

  @Transactional
  public void openWallet(UUID memberId) {
    open(memberRepository.getReferenceById(memberId));
  }

  // 접속할 때마다 부른다. 그날 처음이면 일일 보상을 준다
  @Transactional
  public CreditStatus visit(Member member) {
    CreditWallet wallet = open(member);
    int reward = giveDailyReward(wallet, member);
    return toStatus(wallet, reward);
  }

  // 답을 만들기 전에 먼저 뺀다. 그래야 동시에 물어도 잔액보다 많이 쓰지 못한다. 모자라면 비어 있다
  @Transactional
  public Optional<CreditHistory> payForQuestion(UUID memberId) {
    return payForQuestion(memberId, null);
  }

  // shownPrice는 화면에서 안내한 가격이다. 안내하지 않았으면 null이다
  @Transactional
  public Optional<CreditHistory> payForQuestion(UUID memberId, Integer shownPrice) {
    Member member = memberRepository.findById(memberId)
        .orElseThrow(() -> new CustomException(ErrorCode.UNAUTHORIZED));
    CreditWallet wallet = open(member);
    // 앱을 켜 둔 채 자정을 넘긴 학생도 보상을 받고 물을 수 있게 한다
    giveDailyReward(wallet, member);
    int price = getPrice(SettingDefinition.CREDIT_QUESTION_PRICE, shownPrice);
    if (wallet.balance() < price) {
      return Optional.empty();
    }
    return Optional.of(spend(wallet, CreditHistoryType.QUESTION, price, null, null));
  }

  // 그사이 탈퇴했으면 돌려줄 지갑이 없다
  @Transactional
  public void refundQuestion(CreditHistory payment) {
    creditWalletRepository.findForUpdate(payment.getMemberId()).ifPresent(wallet -> change(wallet,
        CreditHistoryType.QUESTION_REFUND, -payment.getPaidAmount(), -payment.getEarnedAmount(), null, null));
  }

  // 챗봇이 답할 때 쓰는 지금 금액. 관리자가 바꾸면 다음 답부터 바뀐다
  public String describeAmounts() {
    CreditRewardResponse rewards = getRewards();
    return """
        AI 질문 한 번 %d, 시간표 마법사에서 글을 조건으로 바꾸기 한 번 %1$d, 족보 하나 사기 %d 크레딧을 쓴다. \
        받는 크레딧은 매일 처음 들어오기 %d, 강의평 쓰기 %d, 족보 올리기 %d, 내 족보가 팔릴 때 %d, 내 족보가 좋아요를 받을 때 %d, \
        글이나 강의평이 좋아요를 받을 때 %d(하루 %d까지)이다. 0이면 지금은 주지 않는다. 미션마다 받는 금액은 크레딧 화면에 나온다."""
        .formatted(settingService.getInt(SettingDefinition.CREDIT_QUESTION_PRICE), settingService.getInt(SettingDefinition.CREDIT_EXAM_PRICE),
            rewards.daily(), rewards.review(), rewards.examUpload(), rewards.examSale(), rewards.examLike(), rewards.like(), rewards.likeDailyLimit());
  }

  @Transactional(readOnly = true)
  public CreditStatus getStatus(UUID memberId) {
    return toStatus(creditWalletRepository.findById(memberId).orElseThrow(), 0);
  }

  @Transactional(readOnly = true)
  public PagedModel<MemberCreditHistoryResponse> searchHistories(String query, CreditHistoryType type, int page) {
    Set<CreditHistoryType> types = type == null ? EnumSet.allOf(CreditHistoryType.class) : EnumSet.of(type);
    return new PagedModel<>(creditHistoryRepository.search(query, types, PageRequest.of(page, PAGE_SIZE))
        .map(MemberCreditHistoryResponse::from));
  }

  @Transactional(readOnly = true)
  public List<CreditMemberResponse> searchMembers(String query) {
    return memberRepository.findTop20ByStudentIdStartingWithOrNameStartingWithOrderByStudentId(query, query).stream()
        .map(CreditMemberResponse::from)
        .toList();
  }

  @Transactional
  public CreditResponse getMemberCredit(UUID memberId, int page) {
    return toResponse(open(findMember(memberId)), page, true);
  }

  @Transactional(readOnly = true)
  public CreditSummaryResponse getSummary() {
    Instant today = LocalDate.now(SEOUL).atStartOfDay(SEOUL).toInstant();
    Total total = creditHistoryRepository.sumSince(today);
    return new CreditSummaryResponse(creditWalletRepository.sumBalance(), total.getGiven(), total.getUsed(),
        questionHistoryRepository.countByCreatedAtGreaterThanEqual(today),
        settingService.getInt(SettingDefinition.CHAT_DAILY_ANSWERS), memberRepository.countByConsentedAtIsNotNull());
  }

  // 지갑을 여러 개 잠그므로, 다른 작업과 서로 기다리지 않게 회원 번호 순서로 잠근다
  @Transactional
  public void grantToAll(CreditGrantRequest request, String handledBy) {
    memberRepository.findByConsentedAtIsNotNullOrderById().forEach(member ->
        earn(open(member), CreditHistoryType.ADMIN, request.amount(), request.reason().strip(), handledBy));
    adminActionRepository.insert(handledBy, AdminActionType.CREDIT_GIVE_ALL, "%d 크레딧 · %s".formatted(request.amount(), request.reason().strip()));
  }

  @Transactional
  public CreditResponse adjust(UUID memberId, CreditAdjustRequest request, String handledBy) {
    if (request.amount() == 0) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
    Member member = findMember(memberId);
    CreditWallet wallet = open(member);
    if (request.amount() > 0) {
      earn(wallet, CreditHistoryType.ADMIN, request.amount(), request.reason().strip(), handledBy);
    } else {
      spend(wallet, CreditHistoryType.ADMIN, -request.amount(), request.reason().strip(), handledBy);
    }
    adminActionRepository.insert(handledBy, request.amount() > 0 ? AdminActionType.CREDIT_GIVE : AdminActionType.CREDIT_TAKE,
        member.getStudentId(), "%d 크레딧 · %s".formatted(Math.abs(request.amount()), request.reason().strip()));
    return toResponse(wallet, 0, true);
  }

  // 같은 key로는 한 번만 준다. 받을 수 없으면 조용히 넘어간다
  @Transactional
  public void reward(UUID memberId, CreditHistoryType type, String key, String reason) {
    int amount = settingService.getInt(switch (type) {
      case LIKE -> SettingDefinition.CREDIT_LIKE_AMOUNT;
      case REVIEW -> SettingDefinition.CREDIT_REVIEW_AMOUNT;
      case EXAM_UPLOAD -> SettingDefinition.CREDIT_EXAM_UPLOAD_AMOUNT;
      case EXAM_LIKE -> SettingDefinition.CREDIT_EXAM_LIKE_AMOUNT;
      default -> throw new IllegalArgumentException(type.name());
    });
    CreditWallet wallet = open(findMember(memberId));
    if (amount == 0 || type == CreditHistoryType.LIKE && isOverLikeLimit(memberId, amount)) {
      return;
    }
    if (creditRewardRepository.record(memberId, type, key, amount)) {
      earn(wallet, type, amount, reason, null);
    }
  }

  // 지갑을 잠근 뒤에 once를 불러, 처음 남긴 것일 때만 준다
  @Transactional
  public boolean earnOnce(Member member, CreditHistoryType type, int amount, String reason, BooleanSupplier once) {
    CreditWallet wallet = open(member);
    if (!once.getAsBoolean()) {
      return false;
    }
    earn(wallet, type, amount, reason, null);
    return true;
  }

  // 오늘까지 이어서 접속한 날 수. visit을 먼저 불러야 오늘이 들어간다
  @Transactional(readOnly = true)
  public int getStreakDays(Member member) {
    return creditWalletRepository.findStreakDays(hash("daily-credit:", member)).orElse(1);
  }

  // 미션을 받은 기록은 탈퇴하고 다시 가입해도 이어지게 학번으로 남긴다
  public String missionClaimer(Member member) {
    return hash("mission-claim:", member);
  }

  @Transactional
  public void charge(UUID memberId, int amount, String reason) {
    change(open(findMember(memberId)), CreditHistoryType.CHARGE, amount, 0, reason, null);
  }

  // 산 크레딧에서 최대 amount만큼 빼고 뺀 양을 돌려준다
  @Transactional
  public int takeCharged(UUID memberId, int amount, String reason) {
    CreditWallet wallet = open(findMember(memberId));
    int taken = Math.min(wallet.getPaid(), amount);
    if (taken > 0) {
      change(wallet, CreditHistoryType.CHARGE_REFUND, -taken, 0, reason, null);
    }
    return taken;
  }

  @Transactional(readOnly = true)
  public int getChargedBalance(UUID memberId) {
    return creditWalletRepository.findById(memberId).map(CreditWallet::getPaid).orElse(0);
  }

  // 두 지갑은 회원 번호 순서로 잠가야 서로 사고팔 때 기다리다 멈추지 않는다
  @Transactional
  public ExamPayment payForExam(UUID buyerId, UUID sellerId, String courseName, Integer shownPrice) {
    Map<UUID, CreditWallet> wallets = openAll(Stream.of(buyerId, sellerId));
    int price = getPrice(SettingDefinition.CREDIT_EXAM_PRICE, shownPrice);
    int sellerAmount = Math.min(settingService.getInt(SettingDefinition.CREDIT_EXAM_SELLER_AMOUNT), price);
    CreditHistory payment = spend(wallets.get(buyerId), CreditHistoryType.EXAM_PURCHASE, price, courseName, null);
    if (sellerAmount > 0) {
      earn(wallets.get(sellerId), CreditHistoryType.EXAM_SALE, sellerAmount, courseName, null);
    }
    return new ExamPayment(buyerId, -payment.getPaidAmount(), -payment.getEarnedAmount(), sellerAmount);
  }

  // 구매자에게는 낸 그대로 돌려주고, 판매자에게서는 받은 크레딧이 남은 만큼만 회수한다. 산 크레딧은 건드리지 않는다
  // 그 자료로 받은 좋아요 보상도 함께 회수하고, uploadRewardKey가 있으면 올리기 보상도 회수한다
  @Transactional
  public void refundExam(UUID sellerId, List<ExamPayment> payments, String courseName, String likeRewardPrefix, String uploadRewardKey) {
    Map<UUID, CreditWallet> wallets = openAll(
        Stream.concat(payments.stream().map(ExamPayment::buyerId), Stream.ofNullable(sellerId)));
    payments.forEach(payment -> change(wallets.get(payment.buyerId()), CreditHistoryType.EXAM_REFUND,
        payment.paid(), payment.earned(), courseName, null));
    if (sellerId != null) {
      CreditWallet seller = wallets.get(sellerId);
      int uploadReward = uploadRewardKey == null ? 0 : creditRewardRepository.cancel(sellerId, uploadRewardKey);
      int likeReward = creditRewardRepository.cancelAll(sellerId, likeRewardPrefix);
      int amount = Math.min(payments.stream().mapToInt(ExamPayment::sellerAmount).sum() + uploadReward + likeReward, seller.getEarned());
      if (amount > 0) {
        change(seller, CreditHistoryType.EXAM_TAKE_BACK, 0, -amount, courseName, null);
      }
    }
  }

  private Map<UUID, CreditWallet> openAll(Stream<UUID> memberIds) {
    return memberIds.distinct().sorted()
        .collect(Collectors.toMap(Function.identity(), id -> open(findMember(id)), (first, same) -> first, LinkedHashMap::new));
  }

  // 이미 썼으면 남은 만큼만 회수한다
  @Transactional
  public void takeBack(UUID memberId, CreditHistoryType type, String key, String reason) {
    CreditWallet wallet = open(findMember(memberId));
    int amount = Math.min(creditRewardRepository.cancel(memberId, key), wallet.balance());
    if (amount > 0) {
      spend(wallet, type, amount, reason, null);
    }
  }

  // 화면을 열어 둔 사이 관리자가 가격을 바꿨으면, 안내한 것과 다른 크레딧을 쓰지 않게 막는다
  private int getPrice(SettingDefinition definition, Integer shownPrice) {
    int price = settingService.getInt(definition);
    if (shownPrice != null && shownPrice != price) {
      throw new CustomException(ErrorCode.CREDIT_PRICE_CHANGED, "가격이 %,d크레딧으로 바뀌었어요. 확인하고 다시 눌러 주세요.".formatted(price));
    }
    return price;
  }

  private boolean isOverLikeLimit(UUID memberId, int amount) {
    int given = creditRewardRepository.sumSince(memberId, CreditHistoryType.LIKE,
        LocalDate.now(SEOUL).atStartOfDay(SEOUL).toOffsetDateTime());
    return given + amount > settingService.getInt(SettingDefinition.CREDIT_LIKE_DAILY_LIMIT);
  }

  private void earn(CreditWallet wallet, CreditHistoryType type, int amount, String reason, String handledBy) {
    change(wallet, type, 0, amount, reason, handledBy);
  }

  // 받은 크레딧부터 쓰고, 모자라면 산 크레딧을 쓴다
  private CreditHistory spend(CreditWallet wallet, CreditHistoryType type, int amount, String reason, String handledBy) {
    if (wallet.balance() < amount) {
      throw new CustomException(ErrorCode.INSUFFICIENT_CREDIT);
    }
    int fromEarned = Math.min(wallet.getEarned(), amount);
    return change(wallet, type, fromEarned - amount, -fromEarned, reason, handledBy);
  }

  private CreditHistory change(CreditWallet wallet, CreditHistoryType type, int paid, int earned, String reason, String handledBy) {
    wallet.change(paid, earned);
    return creditHistoryRepository.save(
        new CreditHistory(wallet.getMemberId(), type, paid, earned, wallet.balance(), reason, handledBy));
  }

  // 잠그지 않고 먼저 읽으면 JPA가 그 값을 다시 쓰므로, 지갑은 여기서 잠근 채로만 읽는다
  private CreditWallet open(Member member) {
    boolean created = creditWalletRepository.createIfAbsent(member.getId()) == 1;
    CreditWallet wallet = creditWalletRepository.findForUpdate(member.getId()).orElseThrow();
    int amount = settingService.getInt(SettingDefinition.CREDIT_SIGNUP_AMOUNT);
    if (created && amount > 0 && creditWalletRepository.recordSignupGrant(hash("signup-credit:", member)) == 1) {
      earn(wallet, CreditHistoryType.SIGNUP, amount, null, null);
    }
    return wallet;
  }

  private int giveDailyReward(CreditWallet wallet, Member member) {
    int amount = settingService.getInt(SettingDefinition.CREDIT_DAILY_AMOUNT);
    // 보상이 0이어도 연속 출석은 세어야 해서 먼저 남긴다
    if (creditWalletRepository.recordDailyGrant(hash("daily-credit:", member), LocalDate.now(SEOUL)) == 0 || amount == 0) {
      return 0;
    }
    earn(wallet, CreditHistoryType.DAILY, amount, null, null);
    return amount;
  }

  private CreditStatus toStatus(CreditWallet wallet, int dailyReward) {
    return new CreditStatus(wallet.balance(),
        wallet.balance() / settingService.getInt(SettingDefinition.CREDIT_QUESTION_PRICE), dailyReward);
  }

  private Member findMember(UUID memberId) {
    return memberRepository.findById(memberId)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  private CreditResponse toResponse(CreditWallet wallet, int page, boolean forAdmin) {
    return CreditResponse.of(wallet, creditHistoryRepository.findByMemberIdOrderByCreatedAtDescIdDesc(
        wallet.getMemberId(), PageRequest.of(page, PAGE_SIZE)), forAdmin);
  }

  // 학번은 가짓수가 적어 그냥 해시하면 되찾을 수 있으므로 서버 키를 섞는다
  private String hash(String purpose, Member member) {
    try {
      Mac mac = Mac.getInstance("HmacSHA256");
      mac.init(jwtSecretKey);
      return HexFormat.of().formatHex(mac.doFinal((purpose + member.getStudentId()).getBytes(StandardCharsets.UTF_8)));
    } catch (GeneralSecurityException e) {
      throw new IllegalStateException(e);
    }
  }
}
