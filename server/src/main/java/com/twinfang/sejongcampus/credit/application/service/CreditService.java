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
import com.twinfang.sejongcampus.credit.application.dto.response.CreditStatsResponse;
import com.twinfang.sejongcampus.credit.application.dto.response.CreditSummaryResponse;
import com.twinfang.sejongcampus.credit.application.dto.response.MemberCreditHistoryResponse;
import com.twinfang.sejongcampus.credit.core.CreditHistoryType;
import com.twinfang.sejongcampus.credit.core.ExamPayment;
import com.twinfang.sejongcampus.credit.core.ExamTakeBack;
import com.twinfang.sejongcampus.credit.core.CreditStatus;
import com.twinfang.sejongcampus.credit.core.QuestionPayment;
import com.twinfang.sejongcampus.credit.infrastructure.entity.CreditHistory;
import com.twinfang.sejongcampus.credit.infrastructure.entity.CreditWallet;
import com.twinfang.sejongcampus.credit.infrastructure.repository.CreditHistoryRepository.Total;
import com.twinfang.sejongcampus.credit.infrastructure.repository.CreditHistoryRepository;
import com.twinfang.sejongcampus.credit.infrastructure.repository.CreditRewardRepository;
import com.twinfang.sejongcampus.credit.infrastructure.repository.CreditWalletRepository;
import com.twinfang.sejongcampus.credit.infrastructure.repository.ExamDebtRepository;
import com.twinfang.sejongcampus.credit.infrastructure.repository.FreeQuestionRepository;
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
import java.util.Objects;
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
  // 통계에서 AI 질문과 나눠 센다
  private static final String WIZARD_REASON = "시간표 마법사";
  private static final String DEBT_REASON = "지난번에 회수하지 못한 크레딧";

  private final CreditWalletRepository creditWalletRepository;
  private final CreditHistoryRepository creditHistoryRepository;
  private final CreditRewardRepository creditRewardRepository;
  private final FreeQuestionRepository freeQuestionRepository;
  private final ExamDebtRepository examDebtRepository;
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
    return toResponse(open(member), member, page, false);
  }

  public CreditRewardResponse getRewards() {
    return new CreditRewardResponse(settingService.getInt(SettingDefinition.CREDIT_DAILY_AMOUNT),
        0, 0, 0, 0,
        settingService.getInt(SettingDefinition.CREDIT_EXAM_LIKE_AMOUNT),
        Math.min(settingService.getInt(SettingDefinition.CREDIT_EXAM_SELLER_AMOUNT),
            settingService.getInt(SettingDefinition.CREDIT_EXAM_PRICE)));
  }

  @Transactional
  public void openWallet(UUID memberId) {
    open(memberRepository.getReferenceById(memberId));
  }

  // 한 번이라도 가입했으면 참이다. 탈퇴했다가 다시 가입하는 학생도 참이다
  @Transactional(readOnly = true)
  public boolean hasJoined(Member member) {
    return creditWalletRepository.hasJoined(hash("signup-credit:", member), hash("daily-credit:", member), member.getStudentId());
  }

  // 지갑을 연 적이 없는 학생도 탈퇴한 뒤에 가입했던 것을 알 수 있게 남긴다
  @Transactional
  public void recordJoined(Member member) {
    creditWalletRepository.recordSignupGrant(hash("signup-credit:", member));
  }

  // 두 지갑을 회원 번호 순서로 잠근 뒤에 once를 불러, 처음 남긴 것일 때만 준다. 초대한 학생이 탈퇴했으면 inviterId가 null이다
  @Transactional
  public void earnInvite(UUID inviterId, int inviterAmount, UUID inviteeId, int inviteeAmount, BooleanSupplier once) {
    Map<UUID, CreditWallet> wallets = openAll(Stream.concat(Stream.ofNullable(inviterId), Stream.of(inviteeId)));
    if (!once.getAsBoolean()) {
      return;
    }
    if (inviterAmount > 0) {
      earn(wallets.get(inviterId), CreditHistoryType.INVITE, inviterAmount, "초대한 친구가 가입", null);
    }
    if (inviteeAmount > 0) {
      earn(wallets.get(inviteeId), CreditHistoryType.INVITE, inviteeAmount, "초대받아 가입", null);
    }
  }

  // 받은 크레딧이 남은 만큼만 회수하고 산 크레딧은 건드리지 않는다. 탈퇴한 학생이면 id가 null이다
  @Transactional
  public InviteTaken takeInvite(UUID inviterId, int inviterAmount, UUID inviteeId, int inviteeAmount, String reason, String handledBy) {
    Map<UUID, CreditWallet> wallets = openAll(Stream.of(inviterId, inviteeId).filter(Objects::nonNull));
    return new InviteTaken(takeEarned(wallets.get(inviterId), inviterAmount, reason, handledBy),
        takeEarned(wallets.get(inviteeId), inviteeAmount, reason, handledBy));
  }

  private int takeEarned(CreditWallet wallet, int amount, String reason, String handledBy) {
    int taken = wallet == null ? 0 : Math.min(wallet.getEarned(), amount);
    if (taken > 0) {
      change(wallet, CreditHistoryType.INVITE_TAKE_BACK, 0, -taken, reason, handledBy);
    }
    return taken;
  }

  public record InviteTaken(int inviter, int invitee) {
  }

  // 접속할 때마다 부른다. 그날 처음이면 일일 보상을 준다
  @Transactional
  public CreditStatus visit(Member member) {
    CreditWallet wallet = open(member);
    int reward = giveDailyReward(wallet, member);
    return toStatus(wallet, member, reward);
  }

  // 답을 만들기 전에 먼저 뺀다. 그래야 동시에 물어도 잔액보다 많이 쓰지 못한다. 무료 질문부터 쓰고, 크레딧도 모자라면 비어 있다
  @Transactional
  public Optional<QuestionPayment> payForQuestion(UUID memberId) {
    Member member = memberRepository.findById(memberId)
        .orElseThrow(() -> new CustomException(ErrorCode.UNAUTHORIZED));
    CreditWallet wallet = open(member);
    // 앱을 켜 둔 채 자정을 넘긴 학생도 보상을 받고 물을 수 있게 한다
    giveDailyReward(wallet, member);
    String studentHash = freeQuestionHash(member);
    LocalDate today = LocalDate.now(SEOUL);
    if (freeQuestionRepository.use(studentHash, today, settingService.getInt(SettingDefinition.CREDIT_FREE_QUESTIONS))) {
      return Optional.of(new QuestionPayment(studentHash, today, null));
    }
    int price = settingService.getInt(SettingDefinition.CREDIT_QUESTION_PRICE);
    if (wallet.balance() < price) {
      return Optional.empty();
    }
    return Optional.of(new QuestionPayment(null, null, spend(wallet, CreditHistoryType.QUESTION, price, null, null)));
  }

  @Transactional
  public void refundQuestion(QuestionPayment payment) {
    if (payment.credit() == null) {
      freeQuestionRepository.giveBack(payment.studentHash(), payment.usedOn());
    } else {
      refund(payment.credit());
    }
  }

  // 시간표 마법사는 무료 질문을 쓰지 않는다. shownPrice는 화면에서 안내한 가격이다
  @Transactional
  public CreditHistory payForWizard(UUID memberId, Integer shownPrice) {
    Member member = memberRepository.findById(memberId)
        .orElseThrow(() -> new CustomException(ErrorCode.UNAUTHORIZED));
    CreditWallet wallet = open(member);
    giveDailyReward(wallet, member);
    return spend(wallet, CreditHistoryType.QUESTION, getPrice(SettingDefinition.CREDIT_WIZARD_PRICE, shownPrice), WIZARD_REASON, null);
  }

  // 그사이 탈퇴했으면 돌려줄 지갑이 없다
  @Transactional
  public void refund(CreditHistory payment) {
    creditWalletRepository.findForUpdate(payment.getMemberId()).ifPresent(wallet -> change(wallet,
        CreditHistoryType.QUESTION_REFUND, -payment.getPaidAmount(), -payment.getEarnedAmount(), payment.getReason(), null));
  }

  // 챗봇이 답할 때 쓰는 지금 금액. 관리자가 바꾸면 다음 답부터 바뀐다
  public String describeAmounts() {
    CreditRewardResponse rewards = getRewards();
    return """
        AI 질문은 날마다 %d번 무료이고(쌓이지 않고 밤 12시에 다시 채움) 그다음부터 한 번에 %d, 시간표 마법사에서 글을 조건으로 바꾸기 한 번 %d, \
        족보 하나 사기 %d 크레딧을 쓴다. 받는 크레딧은 매일 처음 들어오기 %d, 연속 출석 7, 14, 21, 28일마다 %d, 30일에 %d, \
        내 족보가 팔릴 때 %d, 내 족보가 좋아요를 받을 때 %d, 초대한 친구가 처음 가입할 때마다 %d, 초대받아 처음 가입할 때 %d이다. 0이면 지금은 주지 않는다. 미션마다 받는 금액은 크레딧 화면에 나온다."""
        .formatted(settingService.getInt(SettingDefinition.CREDIT_FREE_QUESTIONS), settingService.getInt(SettingDefinition.CREDIT_QUESTION_PRICE),
            settingService.getInt(SettingDefinition.CREDIT_WIZARD_PRICE), settingService.getInt(SettingDefinition.CREDIT_EXAM_PRICE),
            rewards.daily(), settingService.getInt(SettingDefinition.CREDIT_STREAK_7_AMOUNT),
            settingService.getInt(SettingDefinition.CREDIT_STREAK_30_AMOUNT), rewards.examSale(), rewards.examLike(),
            settingService.getInt(SettingDefinition.CREDIT_INVITER_AMOUNT), settingService.getInt(SettingDefinition.CREDIT_INVITEE_AMOUNT));
  }

  @Transactional(readOnly = true)
  public CreditStatus getStatus(UUID memberId) {
    return toStatus(creditWalletRepository.findById(memberId).orElseThrow(), findMember(memberId), 0);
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
    Member member = findMember(memberId);
    return toResponse(open(member), member, page, true);
  }

  @Transactional(readOnly = true)
  public CreditSummaryResponse getSummary() {
    Instant today = LocalDate.now(SEOUL).atStartOfDay(SEOUL).toInstant();
    Total total = creditHistoryRepository.sumSince(today);
    return new CreditSummaryResponse(creditWalletRepository.sumBalance(), total.getGiven(), total.getUsed(),
        questionHistoryRepository.countByCreatedAtGreaterThanEqual(today),
        settingService.getInt(SettingDefinition.CHAT_DAILY_ANSWERS), memberRepository.countByConsentedAtIsNotNull());
  }

  // from과 to는 한국 날짜이고 둘 다 들어간다
  @Transactional(readOnly = true)
  public CreditStatsResponse getStats(LocalDate from, LocalDate to) {
    if (to.isBefore(from)) {
      throw new CustomException(ErrorCode.INVALID_REQUEST);
    }
    List<CreditStatsResponse.Row> rows = creditHistoryRepository.sumByType(from.atStartOfDay(SEOUL).toInstant(),
            to.plusDays(1).atStartOfDay(SEOUL).toInstant(), WIZARD_REASON).stream()
        .map(sum -> new CreditStatsResponse.Row(
            sum.getWizard() ? WIZARD_REASON : CreditHistoryType.valueOf(sum.getType()).getLabel(), sum.getGiven(), sum.getUsed()))
        .toList();
    return new CreditStatsResponse(rows, freeQuestionRepository.countBetween(from, to));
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
    return toResponse(wallet, member, 0, true);
  }

  // 같은 key로는 한 번만 준다. 받을 수 없으면 조용히 넘어간다
  @Transactional
  public void reward(UUID memberId, CreditHistoryType type, String key, String reason) {
    int amount = settingService.getInt(switch (type) {
      case EXAM_LIKE -> SettingDefinition.CREDIT_EXAM_LIKE_AMOUNT;
      default -> throw new IllegalArgumentException(type.name());
    });
    CreditWallet wallet = open(findMember(memberId));
    if (amount > 0 && creditRewardRepository.record(memberId, type, key, amount)) {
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
      takeDebt(wallets.get(sellerId), sellerAmount);
    }
    return new ExamPayment(buyerId, -payment.getPaidAmount(), -payment.getEarnedAmount(), sellerAmount);
  }

  // 판매 크레딧을 준 바로 뒤에, 회수하지 못했던 양을 그 안에서 뺀다
  private void takeDebt(CreditWallet seller, int sellerAmount) {
    String studentHash = examDebtHash(findMember(seller.getMemberId()));
    int debt = examDebtRepository.find(studentHash);
    int amount = Math.min(debt, sellerAmount);
    if (amount > 0) {
      examDebtRepository.save(studentHash, debt - amount);
      change(seller, CreditHistoryType.EXAM_TAKE_BACK, 0, -amount, DEBT_REASON, null);
    }
  }

  // 구매자에게는 낸 그대로 돌려주고, 판매자에게서는 받은 크레딧에서 회수한다. 산 크레딧은 건드리지 않고, 모자란 양은 다음 판매 크레딧에서 뺀다
  // 그 자료로 받은 좋아요 보상도 함께 회수하고, uploadRewardKey가 있으면 올리기 보상도 회수한다
  @Transactional
  public ExamTakeBack refundExam(UUID sellerId, List<ExamPayment> payments, String courseName, String likeRewardPrefix, String uploadRewardKey) {
    Map<UUID, CreditWallet> wallets = openAll(
        Stream.concat(payments.stream().map(ExamPayment::buyerId), Stream.ofNullable(sellerId)));
    payments.forEach(payment -> change(wallets.get(payment.buyerId()), CreditHistoryType.EXAM_REFUND,
        payment.paid(), payment.earned(), courseName, null));
    if (sellerId == null) {
      return new ExamTakeBack(0, 0);
    }
    CreditWallet seller = wallets.get(sellerId);
    int uploadReward = uploadRewardKey == null ? 0 : creditRewardRepository.cancel(sellerId, uploadRewardKey);
    int likeReward = creditRewardRepository.cancelAll(sellerId, likeRewardPrefix);
    int amount = payments.stream().mapToInt(ExamPayment::sellerAmount).sum() + uploadReward + likeReward;
    int taken = Math.min(amount, seller.getEarned());
    if (taken > 0) {
      change(seller, CreditHistoryType.EXAM_TAKE_BACK, 0, -taken, courseName, null);
    }
    if (amount > taken) {
      String studentHash = examDebtHash(findMember(sellerId));
      examDebtRepository.save(studentHash, examDebtRepository.find(studentHash) + amount - taken);
    }
    return new ExamTakeBack(taken, amount - taken);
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
    // 가입 크레딧이 0이어도 가입한 적이 있는지 알 수 있게 먼저 남긴다
    if (created && creditWalletRepository.recordSignupGrant(hash("signup-credit:", member)) == 1 && amount > 0) {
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

  private CreditStatus toStatus(CreditWallet wallet, Member member, int dailyReward) {
    int freeQuestions = Math.max(0, settingService.getInt(SettingDefinition.CREDIT_FREE_QUESTIONS)
        - freeQuestionRepository.countUsed(freeQuestionHash(member), LocalDate.now(SEOUL)));
    return new CreditStatus(wallet.balance(),
        freeQuestions + wallet.balance() / settingService.getInt(SettingDefinition.CREDIT_QUESTION_PRICE), dailyReward, freeQuestions);
  }

  private String freeQuestionHash(Member member) {
    return hash("free-question:", member);
  }

  private String examDebtHash(Member member) {
    return hash("exam-debt:", member);
  }

  private Member findMember(UUID memberId) {
    return memberRepository.findById(memberId)
        .orElseThrow(() -> new CustomException(ErrorCode.RESOURCE_NOT_FOUND));
  }

  private CreditResponse toResponse(CreditWallet wallet, Member member, int page, boolean forAdmin) {
    return CreditResponse.of(wallet, examDebtRepository.find(examDebtHash(member)), creditHistoryRepository.findByMemberIdOrderByCreatedAtDescIdDesc(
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
